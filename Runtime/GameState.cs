using Godot;
using System;
using D=Godot.Collections.Dictionary;
using A=Godot.Collections.Array;

namespace ChimneyCity;

// Godot collection properties preserve the v1 Variant save format while UI scripts migrate.
public partial class GameState : RefCounted
{
    internal Campaign World;
    public string save_path {get;set;}=OS.HasFeature("editor")?"res://rivet_1.save":"user://rivet_1.save";
    public bool recovered {get;private set;}
    public string area {get;set;}="street";
    public Vector2I pos {get;set;}=new(5,8);
    public string gun {get;set;}="铆钉手枪";
    public A party {get;set;}=new(){"主角"};
    public A hp {get;set;}=new(){36};
    public A history {get;set;}=new(){"亚瑟的纸条  ·  去铆钉街东端，截住零号死账。"};
    public D flags {get;set;}=new();
    public D bodies {get;set;}=new();
    public D items {get;set;}=new(){["凝血血清"]=3,["克朗"]=18,["废零件"]=2,["短管气步枪"]=1,["铆钉斧"]=1,["衬钢背心"]=1,["黄铜瞄镜"]=1};
    public D boxes {get;set;}=new(){
        ["box"]=new D{["双管霰弹枪"]=1,["凝血血清"]=2,["废零件"]=3},
        ["medicine"]=new D{["发条足环"]=1,["凝血血清"]=2},
        ["donations"]=new D{["捐款回执"]=1},
        ["notes"]=new D{["巡夜人手记"]=1},
        ["locker"]=new D{["锅炉重锤"]=1,["铆接胸甲"]=1,["废零件"]=3}
    };
    public A FIELDS {get;}=new(){"area","party","hp","pos","flags","items","gun","boxes","bodies","history"};
    public A ORIGINS {get;}=new(){"负债的粗改老兵","破产的旧贵族后裔","缄默医馆孤儿","逃亡的雾生者","清算所底层账房","灰林寻踪来客"};
    public A JOBS {get;}=new(){"斗士","街头人","机工师","以太学者","圣堂骑士","旧教神甫","雾生者","灰林行者"};
    public A SKILLS {get;}=new(){"气压重击","破绽射击","电弧扳手","谐振咒卡","圣堂冲击","凝血祷仪","雾潮爆发","荆棘弹"};
    public A CLOCK {get;}=new(){"债务","恐惧","愤怒","机械","复古","荒野","雾","绝望"};
    public A SLOTS {get;}=new(){"枪械","随身兵器","护甲","饰品"};
    public D KIT {get;}=new();
    public A ALLOWED {get;}=new();
    public GameState() {
        foreach(var (key,stats) in Rules.equipment) {
            var row=new A();
            for(int i=0;i<stats.Length;i++) {
                if(i==1) row.Add(stats[i]); else row.Add((int)stats[i]);
            }
            KIT[key=="-"?"":key]=row;
        }
        foreach(var allowed in Rules.Classes) {
            var row=new A();
            foreach(var job in allowed) row.Add(job);
            ALLOWED.Add(row);
        }
    }
    // A fight owns only mutable state. The journal is append-only and rolls back to a cursor.
    public D Checkpoint() {
        var snapshot=new D();
        foreach(var key in FIELDS) {
            var name=key.AsString();
            if(name=="history") continue;
            if(name=="flags") {
                var copy=flags.Duplicate(false);
                copy.Remove("types");
                snapshot[name]=copy;
            } else snapshot[name]=Get(name);
        }
        snapshot["cursor"]=history.Count;
        return snapshot.Duplicate(true);
    }
    public void Restore(D snapshot) {
        int cursor=snapshot["cursor"].AsInt32();
        var types=flags["types"].AsGodotArray();
        history.Resize(cursor); types.Resize(cursor);
        foreach(var key in FIELDS) if(key.AsString()!="history") Set(key.AsString(),snapshot[key]);
        flags["types"]=types;
    }
    public D JournalPage(string category,string query,int offset) {
        const int limit=100;
        var rows=new System.Collections.Generic.List<string>();
        var types=flags["types"].AsGodotArray();
        string needle=query.Trim();
        for(int i=history.Count-1;i>=0;i--) {
            var tag=types[i].AsString();
            if(category!="全部" && tag!=category && !(category=="队伍与后果" && tag=="剧情")) continue;
            string entry=history[i].AsString();
            if(!entry.Contains(needle,StringComparison.OrdinalIgnoreCase)) continue;
            if(offset>0) { offset--; continue; }
            if(rows.Count==limit) {
                rows.Reverse();
                return new D{["older"]=true,["text"]=string.Join("\n\n",rows)};
            }
            rows.Add($"{i+1:000}    {tag}    {entry}");
        }
        rows.Reverse();
        return new D{["older"]=false,["text"]=string.Join("\n\n",rows)};
    }
    public bool write(string path) {
        var data=new D();
        foreach(var key in FIELDS) data[key]=Get(key.AsString());
        return World.WriteSave(path,data);
    }
    public bool read_save(string path) {
        var data=World.ReadSave(path);
        if(data.Count==0) return false;
        recovered=data.ContainsKey("recovered");
        foreach(var key in FIELDS) Set(key.AsString(),data[key]);
        setup();
        return true;
    }
    public void setup() {
        if(!flags.ContainsKey("rivet.wounded")) flags["rivet.wounded"]=new A();
        if(!flags.ContainsKey("crew")) {
            flags.Merge(new D{["crew"]=new A(),["origin"]=0,["job"]=0,["rep"]=new A{0,0,0},
                ["clock"]=new A{0,0,0,0,0,0,0,0},["spares"]=new D(),["types"]=new A()});
            if(flags.ContainsKey("pipe")) flags["camp"]="cut";
            if(flags.ContainsKey("debt")) flags["clinic"]="pay";
            if(flags.TryGetValue("post",out var post)&&post.VariantType==Variant.Type.Bool&&post.AsBool()) flags["post"]="proof";
            if(!boxes.ContainsKey("notes")) boxes["notes"]=new D{["巡夜人手记"]=1};
            if(!boxes.ContainsKey("donations")) {
                bool hasReceipt=items.ContainsKey("捐款回执") || flags.ContainsKey("debt") ||
                    (boxes.TryGetValue("medicine",out var box) && box.AsGodotDictionary().ContainsKey("捐款回执"));
                boxes["donations"]=hasReceipt ? new D() : new D{["捐款回执"]=1};
            }
        }
        var types=flags["types"].AsGodotArray();
        while(types.Count<history.Count) types.Add("剧情");
        var crew=flags["crew"].AsGodotArray();
        while(crew.Count<party.Count) {
            int i=crew.Count;
            string[] row=Rules.Recruit(["recruit",party[i].AsString(),flags["job"].AsInt32().ToString(),gun]).Split(' ');
            int max=int.Parse(row[1]);
            crew.Add(new D{["job"]=int.Parse(row[0]),["gear"]=new A{row[2],row[3],"旧皮外套",""},
                ["ammo"]=int.Parse(row[4]),["jam"]=false,["wear"]=100,["cap"]=max});
            if(i!=0 && hp[i].AsInt32()==24) hp[i]=max;
        }
        // Early saves only had display names. Keep a durable character key from now on.
        for(int i=0;i<party.Count;i++) {
            var actor=member(i);
            if(!actor.ContainsKey("id")) actor["id"]=ActorId(party[i].AsString());
        }
    }
    internal static string ActorId(string name)=>name switch {
        "主角"=>"hero","奥托"=>"otto","格雷戈"=>"greg","小芬恩"=>"finn",
        _=>throw new InvalidOperationException("Missing character id: "+name)
    };
    // Legacy saves index the three relationships independently of recruitment order.
    internal static int RelationshipSlot(string id)=>id switch {"otto"=>0,"greg"=>1,"finn"=>2,_=>-1};
    internal static bool Present(string id,D flags,A party) {
        var crew=flags.TryGetValue("crew",out var rows)?rows.AsGodotArray():null;
        for(int i=0;i<party.Count;i++) {
            string key=crew!=null && i<crew.Count && crew[i].AsGodotDictionary().TryGetValue("id",out var saved)
                ? saved.AsString():ActorId(party[i].AsString());
            if(key==id) return true;
        }
        return false;
    }
    public string display_name(int i)=>i==0 && flags.TryGetValue("hero.name",out var alias)
        ? alias.AsString() : party[i].AsString();
    public D member(int i)=>flags["crew"].AsGodotArray()[i].AsGodotDictionary();
    public int stat(int i,int n) {
        int total=0;
        foreach(var item in member(i)["gear"].AsGodotArray())
            if(item.AsString()!="") total+=(int)Rules.equipment[item.AsString()][n];
        return total;
    }
    public int ac(int i)=>Rules.Armour[member(i)["job"].AsInt32()]+stat(i,6);
    int Count(string key)=>items.TryGetValue(key,out var n)?n.AsInt32():0;
    public void add(string item,int amount) {
        int n=Count(item)+amount;
        if(n>0) items[item]=n; else items.Remove(item);
    }
    public bool swap(int index,string item,int slot) {
        if(slot<0||slot>3) return false;
        var m=member(index);
        var gear=m["gear"].AsGodotArray();
        var old=gear[slot].AsString();
        var spares=flags["spares"].AsGodotDictionary();
        var pool=spares.TryGetValue(item,out var v)?v.AsGodotArray():new A();
        var spare=pool.Count==0?new A{-1,false}:pool[0].AsGodotArray();
        var response=Rules.Swap(["swap",slot.ToString(),old==""?"-":old,item==""?"-":item,Count(item).ToString(),
            spare[0].AsInt32().ToString(),spare[1].AsBool()?"1":"0"]);
        if(response=="no") return false;
        if(old.Length>0) add(old,1);
        if(item.Length>0) add(item,-1);
        if(slot==0) {
            if(!spares.ContainsKey(old)) spares[old]=new A();
            spares[old].AsGodotArray().Add(new A{m["ammo"],m["jam"]});
            if(pool.Count>0) pool.RemoveAt(0);
            var fields=response.Split(',');
            m["ammo"]=int.Parse(fields[0]); m["jam"]=fields[1]=="1";
            if(index==0) gun=item;
        }
        gear[slot]=item;
        return true;
    }
    public string describe(string item) {
        if(item=="") return "空槽";
        if(!Rules.equipment.TryGetValue(item,out var v)) return item switch {
            "凝血血清"=>"回复 15 生命，可救起倒地队友","废零件"=>"奥托可用来修复义体","捐款回执"=>"向守灵修女出示可结清欠款",
            "巡夜人手记"=>"北面亮绿灯的是医馆，南面是老兵营地。","克朗"=>"城市通货",_=>""};
        var text=v[0]<2 ? $"伤害 {v[3]+1}–{v[3]+v[2]}  射程 {v[1]}" : $"护甲 {v[6]:+0;-0;0}  移动 {v[7]:+0;-0;0}";
        if(v[5]!=0) text+=$"  命中 {v[5]:+0;-0;0}";
        if(v[4]!=0) text+=$"  弹匣 {v[4]}";
        return text;
    }
}
