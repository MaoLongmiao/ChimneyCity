using Godot;
using System;
using System.Collections.Generic;
using D=Godot.Collections.Dictionary;
namespace ChimneyCity;

internal record Interaction(string Speaker,string Action,string Cue,float Radius=0,string When="");

public partial class WorldScene : Control
{
    readonly Dictionary<string,Interaction> cues=Catalog.Read<Dictionary<string,Interaction>>("Content/interactions.json");
    readonly Dictionary<CanvasItem,Color> hidden=new();
    Node game;
    ColorRect modal;
    Control standard;
    Camera3D camera;
    DialogueFrame frame,aside;
    Tween timer;
    Vector3 target;
    Color tint;
    bool follow,movie;
    CrewActor visitor;
    Node3D movingPart;
    Tween motionTween;
    Vector3 rest;
    string track;
    void AnimateProp(Node3D subject,string id,GameState state) {
        if(movingPart!=null) return;
        var lid=subject.GetNodeOrNull<Node3D>("Lid");
        var wheel=subject.GetNodeOrNull<Node3D>("Wheel");
        var page=subject.GetNodeOrNull<Node3D>("Page");
        movingPart=lid??wheel??page;
        if(movingPart==null) return;
        track=page!=null?"position":"rotation";
        rest=page!=null?movingPart.Position:movingPart.Rotation;
        if(subject.GetNodeOrNull<Node3D>("Contents") is {} contents)
            contents.Visible=state.boxes[id].AsGodotDictionary().Count>0;
        motionTween=movingPart.CreateTween().SetTrans(Tween.TransitionType.Sine).SetEase(Tween.EaseType.InOut);
        if(lid!=null) motionTween.TweenProperty(lid,track,rest+new Vector3(-1.24f,0,0),.48);
        if(page!=null) motionTween.TweenProperty(page,track,rest+(id=="post"?new Vector3(0,-.08f,.41f):new Vector3(0,.2f,.09f)),.4);
        if(wheel!=null) {
            var axis=new Vector3(0,Mathf.Cos(rest.X),Mathf.Sin(rest.X));
            var end=new Basis(axis,id=="winch"?2.4f:.38f)*movingPart.Basis;
            motionTween.TweenProperty(wheel,track,end.GetEuler(),.52);
        }
    }
    bool crouched;
    string lastKey="";
    int witness=-1;
    public bool Active=>Visible && IsVisibleInTree();
    GameState S=>(GameState)game.Get("s").AsGodotObject();
    D Actors=>game.Get("actors").AsGodotDictionary();
    public void Attach(Node host) {
        game=host;
        camera=(Camera3D)game.Get("camera").AsGodotObject();
        modal=GetParent<ColorRect>();
        standard=modal.GetChild<Control>(0);
        SetAnchorsAndOffsetsPreset(LayoutPreset.FullRect);
        Hide();
        frame=new DialogueFrame();
        frame.Mount(this,()=>game.Call("close"));
        aside=new DialogueFrame();
        aside.Mount(modal.GetParent<Control>(),()=>aside.Hide());
        aside.Hide();
        aside.OffsetTop=-185;
        IgnorePointer(aside);
        modal.VisibilityChanged+=()=>{if(!modal.Visible) Finish();else aside.Hide();};
    }
    static void IgnorePointer(Control c) {
        c.MouseFilter=MouseFilterEnum.Ignore;
        foreach(var child in c.GetChildren()) if(child is Control item) IgnorePointer(item);
    }
    public void Aside(string title,string motion,string line,string role) {
        if(modal.Visible || game.Get("battle").AsBool()) return;
        timer?.Kill();
        aside.Modulate=Colors.White;
        aside.Present(game,title,"",motion,line,role,false);
        aside.Show();
        timer=CreateTween();
        timer.TweenInterval(2.3);
        timer.TweenProperty(aside,"modulate:a",0f,.3);
        timer.TweenCallback(Callable.From(aside.Hide));
    }
    static string KeyOf(string id)=>Dossiers.Veteran(id)?"pipe":id.StartsWith("dead_")?"dead":id;
    string Flag(string area,string key) {
        var carrying=key=="memorial" && Catalog.Match("rivet.name=carrying",S.flags,S.party);
        return "near."+area+"."+key+(carrying?".tag":"");
    }
    public void Mark(string id) {
        string key=KeyOf(id);
        if(cues.TryGetValue(key,out var def) && def.Radius>0) S.flags[Flag(S.area,key)]=true;
    }
    // Check each conscious mover, including a travelling companion away from the leader.
    public string Nearby(string destination) {
        witness=-1;
        var state=S;
        var actors=Actors;
        var squad=game.Get("team").AsGodotArray();
        var grid=(AStarGrid2D)game.Get("grid").AsGodotObject();
        string best="";
        float nearest=float.PositiveInfinity;
        foreach(var raw in actors.Keys) {
            string id=raw.AsString(),key=KeyOf(id);
            if(!cues.TryGetValue(key,out var def) || def.Radius<=0) continue;
            if(state.flags.ContainsKey(Flag(state.area,key)) || !Catalog.Match(def.When,state.flags,state.party)) continue;
            if(key=="post" && !state.flags.ContainsKey("gate")) continue;
            if((key=="greg" || key=="finn") && !state.flags.ContainsKey("gate")) continue;
            if(key=="bridge" && state.party.Count<4) continue;
            if(key=="pipe" && game.Get("stealth").AsBool()) continue;
            var obj=(Node3D)actors[raw].AsGodotObject();
            if(!obj.Visible) continue;
            for(int i=0;i<squad.Count;i++) {
                if(state.hp[i].AsInt32()<=0) continue;
                var actor=(Node3D)squad[i].AsGodotObject();
                var delta=obj.Position-actor.Position;
                float dist=delta.Length();
                if(dist>def.Radius || dist>=nearest) continue;
                var mid=actor.Position+delta*.5f;
                if(dist>1.45 && grid.IsPointSolid(new Vector2I(Mathf.RoundToInt(mid.X),Mathf.RoundToInt(mid.Z)))) continue;
                if(destination!="" && KeyOf(destination)==key) continue;
                nearest=dist;witness=i;best=id;
            }
        }
        return best;
    }
    public void ShowScene(string id,string heading,string body,string motion,bool cinematic) {
        string key=KeyOf(id);
        var state=S;
        var squad=game.Get("team").AsGodotArray();
        int index=witness>=0 && witness<squad.Count?witness:game.Get("lead").AsInt32();
        witness=-1;
        var member=(CrewActor)squad[index].AsGodotObject();
        string role=member.role;
        bool known=cues.TryGetValue(key,out var def);
        string name=heading;
        if(known && motion=="") motion=def.Action;
        string cue=known?def.Cue:"";
        if(!Visible) {
            follow=game.Get("follow").AsBool();
            tint=modal.Color;
            foreach(var child in modal.GetParent().GetChildren()) if(child is CanvasItem item && item!=modal) {
                hidden[item]=item.Modulate;
                item.Modulate=Colors.Transparent;
            }
            standard.Hide();
            modal.Color=new Color("03090e14");
            modal.Show();Show();
        }
        movie=cinematic;
        if(!movie) game.Set("follow",false);
        target=member.Position;
        if(Actors.TryGetValue(id,out var other)) {
            var subject=(Node3D)other.AsGodotObject();
            if(!movie) AnimateProp(subject,id,state);
            var diff=subject.Position-member.Position;
            target=subject.Position;
            if(!movie && diff.Length()>.05) member.heading=Mathf.Atan2(diff.X,diff.Z);
            if(subject is CrewActor person && !id.StartsWith("dead_")) {
                role=person.role;
                if(!movie) person.heading=Mathf.Atan2(-diff.X,-diff.Z);
            }
            if(!movie && (state.boxes.ContainsKey(id) || key is "vent" or "bypass")) {
                if(visitor==null) {visitor=member;crouched=member.crouch;}
                member.crouch=true;
            }
        }
        if(id=="arthur") role="veteran";
        if(id=="nurse" && state.flags.ContainsKey("clinic")) motion="修女在床边搁下针线，回过头来。";
        if(key=="pipe" && state.flags.ContainsKey("camp")) motion="我在阀门旁停住脚步，仔细听着管子里的动静。";
        if(key=="bridge" && (state.flags.ContainsKey("death") || state.party.Count<4)) {motion="桥头探照灯扫过铁轨。";cue="";}
        if(key=="valve" && state.flags.ContainsKey("gate")) {motion="阀轮已经拧到了底。";cue="";}
        if(key=="post" && state.flags.TryGetValue("post",out var result)) motion=result.AsString() switch {
            "proof"=>"我把纸带卷起来，藏进外套内袋。",
            "redirect"=>"我拨动坐标盘，黄铜管里传来一声短哨。",
            _=>"我点燃引线，弯下腰躲到墙后。"
        };
        if(key=="arthur" && state.flags.ContainsKey("heard.arthur")) motion="亚瑟摇了摇头，指向空白的签字栏。";
        if(key=="bridge" && heading=="以太觉醒") {role="finn";motion="我半跪在亚瑟身边，伸手探他的鼻息。";}
        if(cue!="" && !movie && lastKey!=key) game.Get("audio").AsGodotObject().Call("cue",cue,-16.0);
        lastKey=key;
        string scene=game.Get("data").AsGodotDictionary()["title"].AsString();
        if(heading.Contains('/')) {
            var names=heading.Split('/',2);
            scene=names[0].Trim();name=names[1].Trim();
        }
        if(key=="nurse" && heading.Contains("夺尸")) name="执事";
        if(name=="执事") role="";
        frame.Present(game,name,scene,motion,body.Trim(),role,!movie);
        if(movie) frame.Reply("跳过演出    空格",Skip,true);
    }
    void Skip()=>game.Get("story").AsGodotObject().Set("skipped",true);
    public Button Choice(string title,int index,bool advance) {
        return frame.Reply(title,()=>{if(!Active) return;game.Get("ui").AsGodotObject().Call("select_reply",index);},advance);
    }
    public void Finish() {
        if(!Visible) return;
        if(!movie) game.Set("follow",follow);
        if(IsInstanceValid(visitor)) visitor.crouch=crouched;
        visitor=null;
        if(IsInstanceValid(movingPart)) {
            motionTween?.Kill();
            movingPart.Set(track,rest);
        }
        movingPart=null;
        motionTween=null;
        foreach(var pair in hidden) if(IsInstanceValid(pair.Key)) pair.Key.Modulate=pair.Value;
        hidden.Clear();lastKey="";
        modal.Color=tint;
        standard.Show();Hide();
    }
    public override void _Process(double delta) {
        if(aside.Visible && (game.Get("paused").AsBool() || game.Get("battle").AsBool() || game.Get("busy").AsBool())) aside.Hide();
        if(!Active || movie) return;
        DialogueCamera.KeepVisible(game,camera,frame,target,delta);
    }
    public override void _Input(InputEvent e) {
        if(aside.Visible && (e is InputEventKey {Pressed:true} || e is InputEventMouseButton {Pressed:true})) aside.Hide();
        if(!Active || e is not InputEventKey {Pressed:true,Echo:false} key) return;
        if(movie) {
            if(key.Keycode is Key.Space or Key.Enter or Key.Escape) Skip();
        } else if(key.Keycode==Key.Escape) game.Call("close");
        else if(!frame.KeyInput(key.Keycode) && key.Keycode==Key.F2) game.Get("ui").AsGodotObject().Call("toggle_scale");
        GetViewport().SetInputAsHandled();
    }
}
