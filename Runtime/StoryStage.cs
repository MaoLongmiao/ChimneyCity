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
    Label heading,speaker,body;
    HBoxContainer answers;
    Vector3 savedFocus,target;
    float savedPitch,savedSize,savedYaw;
    bool savedFollow;
    int page;
    bool waiting,active;
    public bool Playing()=>active;

    static StyleBoxFlat Box(string bg,string border,int pad) {
        var style=new StyleBoxFlat{BgColor=new Color(bg),BorderColor=new Color(border)};
        style.SetBorderWidthAll(1); style.SetCornerRadiusAll(6);
        style.SetContentMarginAll(pad);
        return style;
    }
    Label Line(Control parent,int size,string color) {
        var label=new Label(); parent.AddChild(label);
        label.AddThemeFontSizeOverride("font_size",size);
        label.AddThemeColorOverride("font_color",new Color(color));
        return label;
    }
    void Button(string title,int choice) {
        var b=new Button{Text=title,FocusMode=Control.FocusModeEnum.None,MouseDefaultCursorShape=Control.CursorShape.PointingHand,
            SizeFlagsHorizontal=Control.SizeFlags.ExpandFill,CustomMinimumSize=new(0,48)};
        b.AddThemeFontSizeOverride("font_size",19);
        b.AddThemeStyleboxOverride("normal",Box("203a43","5b817c",9));
        b.AddThemeStyleboxOverride("hover",Box("734529","ffc780",9));
        b.Pressed+=()=>{ if(choice<0) Advance(); else SelectAnswer(choice); };
        answers.AddChild(b);
    }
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
        savedFocus=game.Get("focus").AsVector3(); savedFollow=game.Get("follow").AsBool();
        savedPitch=game.Get("pitch").AsSingle(); savedSize=camera.Size; savedYaw=game.Get("yaw").AsSingle();
        game.Set("busy",true); game.Set("follow",false); hud.Hide();
        var overlay=new Control{Theme=hud.Theme};
        AddChild(overlay);
        overlay.SetAnchorsAndOffsetsPreset(Control.LayoutPreset.FullRect);
        var panel=new PanelContainer();
        overlay.AddChild(panel);
        panel.SetAnchorsAndOffsetsPreset(Control.LayoutPreset.BottomWide);
        panel.OffsetLeft=80; panel.OffsetRight=-80; panel.OffsetBottom=-24; panel.OffsetTop=-246;
        panel.AddThemeStyleboxOverride("panel",Box("0a1621f7","d69d57",18));
        var stack=new VBoxContainer(); panel.AddChild(stack); stack.AddThemeConstantOverride("separation",6);
        heading=Line(stack,16,"8bdccc"); speaker=Line(stack,26,"ffd17e");
        body=Line(stack,22,"fff0da"); body.AutowrapMode=TextServer.AutowrapMode.WordSmart;
        body.SizeFlagsVertical=Control.SizeFlags.ExpandFill;
        answers=new HBoxContainer(); stack.AddChild(answers); answers.AddThemeConstantOverride("separation",10);
        page=0; active=true; ShowBeat();
    }
    void ShowBeat() {
        foreach(var old in answers.GetChildren()) { answers.RemoveChild(old); old.QueueFree(); }
        var beat=beats[page].AsGodotDictionary();
        string actor=beat["actor"].AsString();
        speaker.Text=beat["speaker"].AsString();
        if(actor=="survivor") {
            actor="veteran";
            var injured=flags["rivet.wounded"].AsGodotArray();
            foreach(var key in new[]{"veteran","rub","eth"}) if(!injured.Contains(key)) {actor=key;break;}
            speaker.Text=actor switch {"rub"=>"鲁本","eth"=>"伊森",_=>"赫克"};
            if(injured.Contains(actor)) speaker.Text+="  ·  负伤";
        }
        Node3D subject=null;
        if(actor=="greg") {
            int index=party.IndexOf("格雷戈");
            if(index>=0) subject=(Node3D)game.Get("team").AsGodotArray()[index].AsGodotObject();
        } else if(actors.TryGetValue(actor,out var obj)) subject=(Node3D)obj.AsGodotObject();
        if(subject!=null) target=subject.Position;
        string cue=beat["cue"].AsString();
        if(cue.Length>0) game.Get("audio").AsGodotObject().Call("cue",cue,-15.0);
        heading.Text=$"{script["title"]}      {page+1} / {beats.Count}";
        body.Text=beat["line"].AsString();
        game.Call("record",speaker.Text+"  “"+body.Text+"”","剧情");
        waiting=page==beats.Count-1 && choices.Count>0;
        if(waiting) {
            foreach(var raw in choices) {
                var c=raw.AsGodotDictionary();
                Button($"{answers.GetChildCount()+1}    {c["text"].AsString()}",c["index"].AsInt32());
            }
        } else Button(page==beats.Count-1?"离开    空格":"继续    空格", -1);
    }
    public override void _Process(double delta) {
        if(!active) return;
        float t=1-Mathf.Exp(-6*(float)delta);
        camera.Size=Mathf.Lerp(camera.Size,5.85f,t);
        game.Set("pitch",Mathf.Lerp(game.Get("pitch").AsSingle(),.65f,t));
        game.Set("yaw",Mathf.LerpAngle(game.Get("yaw").AsSingle(),.26f,t));
        game.Set("focus",game.Get("focus").AsVector3().Lerp(target+new Vector3(.22f,.56f,.92f),t));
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
            EndScene(); return;
        }
    }
    public void EndScene() {
        if(!active) return;
        active=false;
        camera.Size=savedSize; game.Set("pitch",savedPitch);game.Set("yaw",savedYaw);
        game.Set("focus",savedFocus);game.Set("follow",savedFollow);
        game.Set("busy",false); hud.Show(); Hide(); game.Call("refresh");
        QueueFree();
    }
    public override void _Input(InputEvent e) {
        if(!active || e is not InputEventKey {Pressed:true,Echo:false} key) return;
        if(key.Keycode==Key.Escape) EndScene();
        else if(key.Keycode==Key.Space || key.Keycode==Key.Enter) Advance();
        else if(waiting && (key.Keycode==Key.Key1 || key.Keycode==Key.Key2)) {
            int slot=key.Keycode==Key.Key1?0:1;
            if(slot<choices.Count) SelectAnswer(choices[slot].AsGodotDictionary()["index"].AsInt32());
        }
        GetViewport().SetInputAsHandled();
    }
}
