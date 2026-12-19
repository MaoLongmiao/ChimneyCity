using Godot;
using System;
using System.Linq;
using D=Godot.Collections.Dictionary;
namespace ChimneyCity;

internal record PrologueText(string[] Origins,string Arthur,string Answer,string Bypass,string Camp,string Clinic,
    string Shortcut,string Thanks,string Post,string Bridge,string LastWords,string Awakening,string Ending);

// The state instance changes on load, restart and defeat. Resolve it at the time of the choice.
public partial class Prologue : RefCounted
{
    internal static readonly PrologueText Lines=Catalog.Read<PrologueText>("Content/prologue.json");
    Node game;
    GameState S=>(GameState)game.Get("s").AsGodotObject();
    D F=>S.flags;
    GodotObject Story=>game.Get("story").AsGodotObject();
    GodotObject Ui=>game.Get("ui").AsGodotObject();
    public void Attach(Node host)=>game=host;
    public string RecruitmentLine(string id)=>Dossiers.Instance[id].Quote;
    public string Opening(int origin)=>Lines.Origins[origin];
    bool Has(string key)=>F.ContainsKey(key);
    string Value(string key,string fallback="")=>F.TryGetValue(key,out var v)?v.AsString():fallback;
    bool Hidden()=>game.Call("hidden_team").AsBool();
    void Page(string name,string body)=>Ui.Call("scene",name,body,"");
    void Option(string title,Action chosen)=>Ui.Call("option",title,Callable.From(chosen));
    void Observe(string line) {
        Record(line);
        game.Call("observation",line);
    }
    void Record(string line)=>game.Call("record",line);
    void Steam(string id) {
        var actor=(Node3D)game.Get("actors").AsGodotDictionary()[id].AsGodotObject();
        game.Call("steam",actor.Position);
    }
    public void Interact(string id) {
        switch(id) {
            case "arthur":
                string intro=RecruitmentLine("arthur");
                Page("老烟枪 · 亚瑟",Opening(F["origin"].AsInt32())+"\n"+Lines.Arthur+"\n“"+intro+"”");
                Option("谁签的命令？",()=>{
                    F["heard.arthur"]=Lines.Answer;
                    Page("老烟枪 · 亚瑟","“"+Lines.Answer+"”");
                    Option("那就让它算错一次。",()=>game.Call("close"));
                });
                break;
            case "bypass":
                if(Has("camp")) {Observe("母管事件已经结束。");return;}
                F["bypass"]=true;
                Record("西侧旁路已卸压，母管关断免检定。");
                if(!Hidden()) {game.Call("observation","旁路已卸压。现在可以直接切断母管。");return;}
                Page("西侧旁路",Lines.Bypass);
                Option("无声切断母管",()=>Story.Call("camp","cut"));
                break;
            case "pipe": case "veteran": case "rub": case "eth":
                F["met.camp"]=true;
                if(Value("camp")=="leave") {Story.Call("encounter","rust");return;}
                if(Has("camp")) Page("老兵工棚",Value("outcome","老兵收起了武器。"));
                else {
                    Page("工棚   /   失控的铁臂",Lines.Camp);
                    Option((Has("bypass") || Hidden()?"免检定":"机械手艺  DC 12")+"   ·   切断供气母管",()=>Story.Call("camp","cut"));
                    Option("联手老兵反击回收队",()=>Story.Call("encounter","workers"));
                    Option("绕道离开",()=>Story.Call("camp","leave"));
                }
                break;
            case "nurse":
                F["met.nurse"]=true;
                if(Has("clinic")) {
                    string line=Value("clinic")=="shortcut"?Lines.Shortcut:Lines.Thanks;
                    F["heard.nurse"]=line;
                    Page("守灵修女","“"+line+"”");
                } else {
                    Page("缄默医馆   /   夺尸",Lines.Clinic);
                    Option("威吓执事，保护遗体    DC 13",()=>Story.Call("clinic","protect"));
                    int coins=S.items.TryGetValue("克朗",out var count)?count.AsInt32():0;
                    Option(S.items.ContainsKey("捐款回执")?"出示捐款回执":$"支付全部 {coins} 克朗",()=>Story.Call("clinic","pay"));
                    if(GameState.Present("otto",F,S.party)) Option("奥托伪造孔位    DC 16    失败则结清余款",()=>Story.Call("clinic","fake"));
                    Option("默许拆卸，交换旁门钥匙",()=>Story.Call("clinic","shortcut"));
                }
                break;
            case "post":
                if(Has("post")) {Observe("邮管已处理。前往东侧的煤码头。");return;}
                Page("气动邮管   /   幽灵指令",Lines.Post);
                Option("保留原始纸带",()=>Post("proof"));
                Option("篡改坐标，把追兵引向黑街",()=>Post("redirect"));
                Option("炸毁邮管枢纽，截断增援",()=>Post("boom"));
                break;
            case "bridge":
                if(Has("boss")) {Observe("前往东侧绞盘放下吊桥。");return;}
                if(S.party.Count<4) {Observe("先找齐奥托、格雷戈和小芬恩。");return;}
                if(Has("death")) {
                    Page("煤码头   /   最后一班吊桥","白雾正在散去。芬恩握紧了拳头，铁鸦还守在绞盘前。");
                    Option("迎战铁鸦",()=>Story.Call("encounter","boss"));
                } else {
                    Page("煤码头   /   最后一班吊桥",Lines.Bridge);
                    Option("检查亚瑟的伤口",Awaken);
                }
                break;
            case "steam": Observe("交战时消耗一次行动引爆，四格内敌人受到 14 点伤害。");return;
            case "winch":
                if(!Has("boss")) {Interact("bridge");return;}
                F["ending"]=true;
                if(game.Get("art").AsGodotObject().Get("drawbridge").AsGodotObject() is Node3D bridge)
                    game.CreateTween().TweenProperty(bridge,"rotation:z",0f,1.2);
                Page("账目平讫",Lines.Ending+"\n\n"+Summary());
                Option("回顾旅程",()=>game.Call("journal"));
                Option("重新开始",()=>Story.Call("title"));
                break;
            default: return;
        }
        game.Call("back");
    }
    public string Summary() {
        var clock=F["clock"].AsGodotArray();
        var rep=F["rep"].AsGodotArray();
        return string.Join("   ",Enumerable.Range(0,S.CLOCK.Count).Select(i=>$"{S.CLOCK[i]} {clock[i]}"))
            +$"\n队友关系   奥托 {rep[0]}   格雷戈 {rep[1]}   芬恩 {rep[2]}\n真死名单    "+(Has("death")?"亚瑟":"无");
    }
    void Post(string choice) {
        if(Has("post")) return;
        F["post"]=choice;
        Story.Call("consequence",choice);
        if(choice=="boom") Steam("post");
        Observe(choice switch {
            "proof"=>"保留了无人签署的铁证。","redirect"=>"追兵转向黑街，巷子里传来惨叫。",
            _=>"地下邮管殉爆，增援指令中断。"
        });
    }
    void Awaken() {
        if(Has("death")) return;
        int finn=Enumerable.Range(0,S.party.Count).First(i=>S.member(i)["id"].AsString()=="finn");
        F["death"]=true;
        F["heard.arthur"]=Lines.LastWords;
        S.member(finn)["job"]=6;
        Steam("bridge");
        Record("亚瑟永久死亡。小芬恩觉醒为雾生者。");
        Page("以太觉醒",string.Format(Lines.Awakening,Lines.LastWords));
        Option("迎战铁鸦",()=>Story.Call("encounter","boss"));
    }
}
