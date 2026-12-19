using Godot;
using System;
using D=Godot.Collections.Dictionary;
using A=Godot.Collections.Array;
namespace ChimneyCity;

public partial class StoryStage : CanvasLayer
{
    Node3D game;
    Control hud;
    Camera3D camera;
    Campaign campaign;
    string sceneId;
    D script,flags,actors;
    A beats,choices,party;
    DialogueFrame frame;
    Vector3 target;
    bool savedFollow;
    int page;
    bool waiting,active;
    public bool Playing()=>active;

    public void Begin(Node3D host,Campaign runtime,string id) {
        if(active) return;
        game=host; campaign=runtime; sceneId=id;
        var state=game.Get("s").AsGodotObject();
        flags=state.Get("flags").AsGodotDictionary();
        party=state.Get("party").AsGodotArray();
        actors=game.Get("actors").AsGodotDictionary();
        script=runtime.PrepareScene(id,state.Get("area").AsString(),flags,party);
        beats=script["beats"].AsGodotArray(); choices=script["options"].AsGodotArray();
        if(beats.Count==0) return;
        Layer=20;
        hud=(Control)game.Get("ui").AsGodotObject().Get("root").AsGodotObject();
        camera=(Camera3D)game.Get("camera").AsGodotObject();
        foreach(var hero in game.Get("team").AsGodotArray())
            ((Sprite3D)hero.AsGodotObject().Get("sprite").AsGodotObject()).NoDepthTest=true;
        savedFollow=game.Get("follow").AsBool();
        game.Set("busy",true); game.Set("follow",false); hud.Hide();
        var overlay=new Control{Theme=hud.Theme};
        AddChild(overlay);
        overlay.SetAnchorsAndOffsetsPreset(Control.LayoutPreset.FullRect);
        frame=new DialogueFrame();
        frame.Mount(overlay,EndScene);
        page=0; active=true; ShowBeat();
    }
    void ShowBeat() {
        var beat=beats[page].AsGodotDictionary();
        string actor=beat["actor"].AsString();
        string speaker=beat["speaker"].AsString();
        if(actor=="survivor") {
            actor="veteran";
            var injured=flags["rivet.wounded"].AsGodotArray();
            foreach(var key in new[]{"veteran","rub","eth"}) if(!injured.Contains(key)) {actor=key;break;}
            speaker=actor switch {"rub"=>"鲁本","eth"=>"伊森",_=>"赫克"};
            if(injured.Contains(actor)) speaker+="  ·  负伤";
        }
        Node3D subject=null;
        if(actor=="greg") {
            int index=party.IndexOf("格雷戈");
            if(index>=0) subject=(Node3D)game.Get("team").AsGodotArray()[index].AsGodotObject();
        } else if(actors.TryGetValue(actor,out var obj)) subject=(Node3D)obj.AsGodotObject();
        if(subject!=null) target=subject.Position;
        string cue=beat["cue"].AsString();
        if(cue.Length>0) game.Get("audio").AsGodotObject().Call("cue",cue,-15.0);
        string heading=$"{script["title"]}      {page+1} / {beats.Count}";
        string body=beat["line"].AsString();
        // Record only the lines actually reached, including the chosen surviving speaker.
        string memory=beat["remember"].AsString(),voice=beat["voice"].AsString();
        if(memory.Length>0) flags[memory]=true;
        if(voice.Length>0) flags["heard."+(voice=="@actor"?actor:voice)]=body;
        game.Call("record",speaker+"  “"+body+"”","剧情");
        string role=actor=="greg"?"greg":Dossiers.Veteran(actor)?"veteran":voice=="nurse"?"nurse":"";
        string motion=actor switch {
            "greg"=>"格雷戈侧过脸，压低了声音。",
            "veteran" or "rub" or "eth"=>page==0?"老兵撑着膝盖站起身，望向工棚深处。":"老兵把枪带翻过来，指了指那块铜牌。",
            "memorial"=>voice=="nurse"?"修女用掌心护住摇曳的烛火。":"我俯下身，借着矿灯辨认上面的刻痕。",
            _=>""
        };
        frame.Present(game,speaker,heading,motion,body,role);
        waiting=page==beats.Count-1 && choices.Count>0;
        if(waiting) {
            foreach(var raw in choices) {
                var c=raw.AsGodotDictionary();
                int choice=c["index"].AsInt32();
                frame.Reply(c["text"].AsString(),()=>SelectAnswer(choice));
            }
        } else frame.Reply(page==beats.Count-1?"离开    空格":"继续    空格", Advance,true);
    }
    public override void _Process(double delta) {
        if(!active) return;
        DialogueCamera.KeepVisible(game,camera,frame,target,delta);
    }
    public void Advance() {
        if(!active || waiting) return;
        if(++page>=beats.Count) { EndScene(); return; }
        ShowBeat();
    }
    public void SelectAnswer(int index) {
        if(!active || !waiting) return;
        foreach(var raw in choices) {
            var c=raw.AsGodotDictionary();
            if(c["index"].AsInt32()!=index) continue;
            string result=campaign.Resolve(sceneId,index,flags,party);
            game.Call("record",result.Length>0 ? result : c["text"].AsString(),"剧情");
            EndScene();
            if(result.Length>0)
                game.Get("scenes").AsGodotObject().Call("Aside",script["title"],c["text"],result,"主角");
            return;
        }
    }
    public void EndScene() {
        if(!active) return;
        active=false;
        game.Set("follow",savedFollow);
        game.Set("busy",false); hud.Show(); Hide(); game.Call("refresh");
        QueueFree();
    }
    public override void _Input(InputEvent e) {
        if(!active || e is not InputEventKey {Pressed:true,Echo:false} key) return;
        if(key.Keycode==Key.Escape) EndScene();
        else frame.KeyInput(key.Keycode);
        GetViewport().SetInputAsHandled();
    }
}
