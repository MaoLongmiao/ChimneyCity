using Godot;
using System;
using System.Linq;
using D = Godot.Collections.Dictionary;
using A = Godot.Collections.Array;
using IO = System.IO;
namespace ChimneyCity;

public partial class Campaign : RefCounted
{
    readonly Catalog catalog=new();
    public GameState NewState()=>new(){World=this};
    public string ExecuteRule(string command) => Rules.Execute(command);
    public string FindScene(string area,string trigger,D flags,A party)=>catalog.FindScene(area,trigger,flags,party);
    public string AuditContent()=>catalog.Audit();
    public string[] Doors(string area)=>catalog.Exits(area);
    public D Destination(string area,string trigger) {
        var door=catalog.Exit(area,trigger);
        return door==null ? new D() : new D { ["area"]=door.To,["pos"]=new Vector2I(door.At[0],door.At[1]) };
    }
    public D LoadMap(string area)=>Json.ParseString(FileAccess.GetFileAsString(catalog.MapPath(area))).AsGodotDictionary();
    public string Objective(string area,D flags,A party)=>catalog.Objective(area,flags,party);
    public string Journal(D flags,A party,string filter)=>catalog.Journal(flags,party,filter);

    public D PrepareScene(string id,string area,D flags,A party) {
        var scene=catalog.Scene(id);
        if(scene.Area!=area) throw new InvalidOperationException(id);
        var beats=new A(); var options=new A();
        foreach(var b in scene.Beats.Where(b=>Catalog.Match(b.When,flags,party)))
            beats.Add(new D {["actor"]=b.Actor,["speaker"]=b.Speaker,["line"]=b.Line,["cue"]=b.Cue,["remember"]=b.Remember,["voice"]=b.Voice});
        if(scene.Choices!=null)
            for(int i=0;i<scene.Choices.Length;i++) {
                var c=scene.Choices[i];
                if(Catalog.Match(c.When,flags,party)) options.Add(new D {["index"]=i,["text"]=c.Text});
            }
        return new D {["title"]=scene.Title,["beats"]=beats,["options"]=options};
    }
    public string Resolve(string id,int index,D flags,A party) {
        var c=catalog.Scene(id).Choices[index];
        if(!Catalog.Match(c.When,flags,party) || string.IsNullOrEmpty(c.Key)) return "";
        if(flags.TryGetValue(c.Key,out var prior) && (prior.AsString()==c.Value || c.When.Length==0)) return "";
        flags[c.Key]=c.Value;
        if(c.Companion.Length>0 && !GameState.Present(c.Companion,flags,party)) return c.Note;
        if(c.Rep!=0) {
            var rel=flags["rep"].AsGodotArray();
            int slot=GameState.RelationshipSlot(c.Companion);
            if(slot<0) throw new InvalidOperationException("Missing relationship slot: "+c.Companion);
            rel[slot]=rel[slot].AsInt32()+c.Rep;
        }
        if(c.Response.Length>0) {
            flags["witness."+id+"."+c.Value]=true;
            return c.Note+c.Response;
        }
        return c.Note;
    }

    const int SaveVersion=2;
    static readonly string[] Required={"area","party","hp","pos","flags","items","gun","boxes","bodies","history"};
    bool Valid(D data) {
        if(!Required.All(k=>data.ContainsKey(k)) || !catalog.HasArea(data["area"].AsString())) return false;
        if(data.TryGetValue("schema",out var version) && version.AsInt32()>SaveVersion) return false;
        if(data["pos"].VariantType!=Variant.Type.Vector2I) return false;
        foreach(var key in new[]{"party","hp","history"}) if(data[key].VariantType!=Variant.Type.Array) return false;
        foreach(var key in new[]{"flags","items","boxes","bodies"}) if(data[key].VariantType!=Variant.Type.Dictionary) return false;
        int count=data["party"].AsGodotArray().Count;
        return count>0 && count==data["hp"].AsGodotArray().Count;
    }
    D ReadOne(string path) {
        using var f=FileAccess.Open(path,FileAccess.ModeFlags.Read);
        if(f==null || f.GetLength()<8) return new();
        var raw=f.GetVar(false);
        if(raw.VariantType!=Variant.Type.Dictionary) return new();
        var data=raw.AsGodotDictionary();
        return Valid(data) ? data : new();
    }
    public D ReadSave(string path) {
        var data=ReadOne(path);
        if(data.Count==0 && FileAccess.FileExists(path+".bak")) {
            data=ReadOne(path+".bak");
            if(data.Count!=0) data["recovered"]=true;
        }
        return data;
    }
    public bool WriteSave(string path,D data) {
        if(!Valid(data)) return false;
        string temp=path+".writing";
        data["schema"]=SaveVersion;
        try {
            using(var f=FileAccess.Open(temp,FileAccess.ModeFlags.Write)) {
                if(f==null) return false;
                f.StoreVar(data,false);
                f.Flush();
                if(f.GetError()!=Error.Ok) return false;
            }
            if(ReadOne(temp).Count==0) return false;
            var target=ProjectSettings.GlobalizePath(path);
            var staged=ProjectSettings.GlobalizePath(temp);
            if(IO.File.Exists(target) && ReadOne(path).Count!=0) IO.File.Replace(staged,target,target+".bak");
            else IO.File.Move(staged,target,true);
            return true;
        } catch(Exception ex) {
            GD.PushError(ex.Message);
            return false;
        } finally {
            if(FileAccess.FileExists(temp)) DirAccess.RemoveAbsolute(ProjectSettings.GlobalizePath(temp));
        }
    }
}
