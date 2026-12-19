using System;
using System.Linq;
using System.Collections.Generic;
using Godot;
namespace ChimneyCity;

internal record Bio(string Name,string Role,string[][] Notes,string Job="",string Gear="",string Skill="",string Quote="");
internal record Entry(string Id,string Name,string Role,string Quote,string[] Notes,int Index);
internal sealed class Dossiers
{
    internal static readonly Dossiers Instance=new();
    readonly Dictionary<string,Bio> pages=Catalog.Read<Dictionary<string,Bio>>("Content/dossiers.json");
    internal Bio this[string id]=>pages[id];
    internal static bool Veteran(string id)=>id is "veteran" or "rub" or "eth";
    internal List<Entry> Read(GameState s)
    {
        var list=new List<Entry>();
        var flags=s.flags;
        bool Has(string key)=>flags.ContainsKey(key);
        bool Match(string when)=>Catalog.Match(when,flags,s.party);
        void Include(string id,int index=-1) {
            var bio=pages[id];
            string name=id=="miner" && (Has("rivet.name") || Has("learned.miner")) ? "埃利斯" : bio.Name;
            string role=id=="hero"?s.ORIGINS[flags["origin"].AsInt32()].AsString():bio.Role;
            string quote=flags.TryGetValue("heard."+id,out var heard)?heard.AsString():bio.Quote;
            if(id=="arthur" && Has("death")) quote=Prologue.Lines.LastWords;
            if(index>=0) name=s.display_name(index);
            if(id=="finn" && Has("death")) role="在吊桥上觉醒";
            var notes=bio.Notes.Where(n=>Match(n[0])).Select(n=>n[1]).ToArray();
            list.Add(new(id,name,role,quote,notes,index));
        }
        for(int i=0;i<s.party.Count;i++) Include(s.member(i)["id"].AsString(),i);
        Include("arthur");
        if(Has("met.camp") || Has("camp"))
            foreach(var id in new[]{"veteran","rub","eth"}) Include(id);
        if(Has("met.nurse") || Has("heard.nurse") || Has("clinic")) Include("nurse");
        if(Has("met.memorial") || Has("rivet.name") || Has("learned.miner")) Include("miner");
        return list;
    }
    internal static string Technique(GameState s,int i) {
        var actor=s.member(i);
        int job=actor["job"].AsInt32();
        if(job==5) return "恢复生命比例最低的队友 15 点生命。";
        if(job is 3 or 6) return "射程 10 格，必定命中。造成 11–18 点伤害，周围敌人受 6 点溅射。"+(job==6?"过载失败会反噬 5 点。":"");
        bool gun=job is 1 or 7;
        string weapon=actor["gear"].AsGodotArray()[gun?0:1].AsString();
        var w=Rules.equipment[weapon];
        string wear=actor["id"].AsString()=="greg" || i==0 && s.flags["origin"].AsInt32()==0 ? "  留意义体磨损。":"";
        return $"{weapon}  ·  {w[1]} 格  ·  命中 +3\n基础伤害 {w[3]+6}–{w[2]+w[3]+5}"+(gun?"，消耗 1 发。":"。")+wear;
    }
}
