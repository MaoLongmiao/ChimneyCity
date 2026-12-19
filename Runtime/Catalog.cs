using Godot;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text.Json;
using D = Godot.Collections.Dictionary;
using A = Godot.Collections.Array;
namespace ChimneyCity;

internal record Chapter(string Id,string Title,int Hours,string Pack);
internal record Manifest(int Schema,Chapter[] Chapters);
internal record Door(string Trigger,string To,int[] At);
internal record Area(string Id,string Map,Door[] Doors);
internal record Stage(string When,string Text,bool Done);
internal record Quest(string Id,string Title,string Area,Stage[] Stages);
internal record Beat(string Actor,string Speaker,string Line,string When="",string Cue="",string Remember="",string Voice="");
internal record Choice(string Text,string When="",string Key="",string Value="",string Note="",int Rep=0,string Companion="",string Response="");
internal record Dialogue(string Area,string Title,Beat[] Beats,Choice[] Choices,string[] Triggers,string When="");
internal record Pack(Area[] Areas,Quest[] Quests,Dictionary<string,Dialogue> Scenes);

// Read definitions once. Only the active map is instantiated, and outcomes live in the save.
internal sealed class Catalog
{
    private static readonly JsonSerializerOptions JsonOptions=new(){PropertyNameCaseInsensitive=true};
    readonly Dictionary<string,Area> areas=new();
    readonly Dictionary<string,Quest> quests=new();
    readonly Dictionary<string,Dialogue> scenes=new();
    readonly Dictionary<string,Chapter> chapters=new();
    readonly Dictionary<(string area,string trigger),List<string>> events=new();
    readonly Dictionary<string,List<Quest>> local=new();
    readonly Dictionary<string,Dictionary<string,Door>> doors=new();
    internal static T Read<T>(string path) =>
        JsonSerializer.Deserialize<T>(FileAccess.GetFileAsString("res://"+path),JsonOptions)
        ?? throw new FormatException(path);
    public Catalog()
    {
        var manifest=Read<Manifest>("Content/campaign.json");
        if(manifest.Schema!=1) throw new FormatException("Unknown campaign format");
        var ids=new HashSet<string>();
        foreach(var c in manifest.Chapters) {
            if(!ids.Add(c.Id)) throw new FormatException(c.Id);
            if(string.IsNullOrEmpty(c.Pack)) continue;
            var pack=Read<Pack>("Content/"+c.Pack);
            foreach(var a in pack.Areas) {
                if(!FileAccess.FileExists("res://"+a.Map)) throw new FormatException(a.Map);
                areas.Add(a.Id,a);
                chapters.Add(a.Id,c);
                doors.Add(a.Id,a.Doors.ToDictionary(d=>d.Trigger));
            }
            foreach(var q in pack.Quests) {
                quests.Add(q.Id,q);
                if(!local.ContainsKey(q.Area)) local[q.Area]=new();
                local[q.Area].Add(q);
            }
            foreach(var (id,scene) in pack.Scenes) {
                scenes.Add(id,scene);
                foreach(var trigger in scene.Triggers) {
                    var key=(scene.Area,trigger);
                    if(!events.ContainsKey(key)) events[key]=new();
                    events[key].Add(id);
                }
            }
        }
        foreach(var q in quests.Values)
            if(!areas.ContainsKey(q.Area)||q.Stages.Length==0) throw new FormatException(q.Id);
        foreach(var (id,s) in scenes)
            if(!areas.ContainsKey(s.Area)||s.Beats.Length==0) throw new FormatException(id);
        foreach(var a in areas.Values)
            foreach(var exit in a.Doors)
                if(!areas.ContainsKey(exit.To)||exit.At.Length!=2) throw new FormatException(exit.Trigger);
    }
    internal string FindScene(string area,string trigger,D flags,A party) {
        if(events.TryGetValue((area,trigger),out var candidates))
            foreach(string id in candidates)
                if(Match(scenes[id].When,flags,party)) return id;
        return "";
    }
    internal bool HasArea(string id)=>areas.ContainsKey(id);
    internal string MapPath(string id)=>"res://"+areas[id].Map;
    internal Door Exit(string area,string trigger)=>doors[area].GetValueOrDefault(trigger);
    internal string[] Exits(string area)=>doors[area].Keys.ToArray();
    internal Dialogue Scene(string id)=>scenes[id];
    internal string ChapterName(string area)=>chapters[area].Title;

    // Predicates are conjunctions of flags, exact outcomes and party membership. Never execute content.
    internal static bool Match(string test,D flags,A party)
    {
        if(string.IsNullOrEmpty(test)) return true;
        foreach(var raw in test.Split('&')) {
            bool inverse=raw.StartsWith('!');
            string token=inverse ? raw[1..] : raw;
            var parts=token.Split('=',2);
            bool ok=token.StartsWith("party:") ? party.Contains(token[6..])
                : flags.TryGetValue(parts[0],out var value) && (parts.Length==1 ? value.AsBool() : value.AsString()==parts[1]);
            if(ok==inverse) return false;
        }
        return true;
    }
    internal string Objective(string area,D flags,A party)
    {
        if(local.TryGetValue(area,out var list))
            foreach(var q in list) {
                var stage=q.Stages.FirstOrDefault(s=>Match(s.When,flags,party));
                if(stage is {Done:false}) return stage.Text;
            }
        return "";
    }
    internal string Journal(D flags,A party,string filter)
    {
        var active=new List<string>();
        var completed=new List<string>();
        foreach(var q in quests.Values) {
            var s=q.Stages.FirstOrDefault(s=>Match(s.When,flags,party));
            if(s==null) continue;
            var entry=$"{ChapterName(q.Area)}    /    {q.Title}\n{s.Text}";
            if(entry.Contains(filter,StringComparison.OrdinalIgnoreCase))
                (s.Done ? completed : active).Add(entry);
        }
        return $"进行中   {active.Count}\n\n{string.Join("\n\n",active)}\n\n已完成   {completed.Count}\n\n{string.Join("\n\n",completed)}";
    }
    internal string Audit()
    {
        foreach(var a in areas.Values) {
            using var doc=JsonDocument.Parse(FileAccess.GetFileAsString(MapPath(a.Id)));
            var map=doc.RootElement;
            var width=map.GetProperty("width").GetInt32();
            var height=map.GetProperty("height").GetInt32();
            if(width>=100 || height>=100) throw new FormatException("Board limit: "+a.Id);
            foreach(var exit in a.Doors)
                if(!map.GetProperty("objects").TryGetProperty(exit.Trigger,out _)) throw new FormatException(exit.Trigger);
            foreach(var key in events.Keys.Where(k=>k.area==a.Id && k.trigger.StartsWith("talk.")))
                if(!map.GetProperty("objects").TryGetProperty(key.trigger[5..],out _)) throw new FormatException(key.trigger);
            foreach(var d in areas.Values.SelectMany(x=>x.Doors).Where(x=>x.To==a.Id)) {
                var x=d.At[0]; var y=d.At[1];
                if(x<1||x>=width||y<1||y>=height) throw new FormatException(a.Id);
                foreach(var r in map.GetProperty("blocks").EnumerateArray())
                    if(x>=r[0].GetInt32() && y>=r[1].GetInt32() && x<r[0].GetInt32()+r[2].GetInt32()
                        && y<r[1].GetInt32()+r[3].GetInt32()) throw new FormatException("Blocked entry "+a.Id);
            }
            foreach(var scene in scenes.Values.Where(s=>s.Area==a.Id))
                foreach(var beat in scene.Beats)
                    if(beat.Actor!="survivor" && beat.Actor!="greg" && !map.GetProperty("objects").TryGetProperty(beat.Actor,out _))
                        throw new FormatException("Missing actor "+beat.Actor);
        }
        return $"{areas.Count} maps / {quests.Count} quests / {scenes.Count} scenes";
    }
}
