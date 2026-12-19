using Godot;
using System;
using System.Collections.Generic;
namespace ChimneyCity;

// A single anchored frame for staged scenes, interactive dialogue and in-world actions.
public partial class DialogueFrame : PanelContainer
{
    Label speaker,action,words,place;
    TextureRect face;
    GridContainer answers;
    Button leave;
    readonly List<Action> replies=new();
    Tween fade;
    bool canSkip;
    public int Options=>replies.Count;
    static StyleBoxFlat Box(string color,string edge,int pad) {
        var s=new StyleBoxFlat {BgColor=new Color(color),BorderColor=new Color(edge)};
        s.SetContentMarginAll(pad);s.SetBorderWidthAll(1);s.SetCornerRadiusAll(6);
        return s;
    }
    static Label Line(Control parent,int size,string ink,bool wrap=false) {
        var l=new Label{MouseFilter=MouseFilterEnum.Ignore};
        parent.AddChild(l);
        l.AddThemeColorOverride("font_color",new Color(ink));
        l.AddThemeFontSizeOverride("font_size",size);
        if(wrap) l.AutowrapMode=TextServer.AutowrapMode.WordSmart;
        return l;
    }
    static Button MakeButton(Control parent,string title,Action onClick) {
        var b=new Button{Text=title,FocusMode=FocusModeEnum.None,MouseDefaultCursorShape=CursorShape.PointingHand,
            SizeFlagsHorizontal=SizeFlags.ExpandFill,CustomMinimumSize=new Vector2(0,43)};
        b.AddThemeFontSizeOverride("font_size",19);
        b.AddThemeColorOverride("font_color",new Color("f4eddc"));
        b.AddThemeStyleboxOverride("normal",Box("18343e","496d70",8));
        b.AddThemeStyleboxOverride("hover",Box("563c25","ffc373",8));
        b.AddThemeStyleboxOverride("pressed",Box("305654","8ceacc",8));
        parent.AddChild(b);
        b.Pressed+=onClick;
        return b;
    }
    internal void Mount(Control parent,Action cancel) {
        parent.AddChild(this);
        SetAnchorsAndOffsetsPreset(LayoutPreset.BottomWide);
        OffsetLeft=63;OffsetRight=-63;OffsetBottom=-24;OffsetTop=-216;
        GrowVertical=GrowDirection.Begin;
        var box=Box("081620f7","ac8957",18);
        box.BorderWidthTop=3;box.ShadowSize=14;box.ShadowColor=new Color("00000070");
        AddThemeStyleboxOverride("panel",box);
        var stack=new VBoxContainer();
        AddChild(stack);stack.AddThemeConstantOverride("separation",10);
        var layout=new HBoxContainer();
        stack.AddChild(layout);layout.AddThemeConstantOverride("separation",20);
        face=new TextureRect{CustomMinimumSize=new Vector2(112,112),ExpandMode=TextureRect.ExpandModeEnum.IgnoreSize,
            StretchMode=TextureRect.StretchModeEnum.KeepAspectCentered,TextureFilter=TextureFilterEnum.Nearest,
            MouseFilter=MouseFilterEnum.Ignore};
        layout.AddChild(face);
        var lines=new VBoxContainer{SizeFlagsHorizontal=SizeFlags.ExpandFill};
        layout.AddChild(lines);lines.AddThemeConstantOverride("separation",5);
        var top=new HBoxContainer();lines.AddChild(top);
        speaker=Line(top,25,"ffd28d");
        place=Line(top,16,"a4bfc2");
        place.SizeFlagsHorizontal=SizeFlags.ExpandFill;
        place.HorizontalAlignment=HorizontalAlignment.Right;
        leave=MakeButton(top,"  离开  Esc  ",cancel);
        leave.SizeFlagsHorizontal=SizeFlags.ShrinkEnd;
        leave.AddThemeFontSizeOverride("font_size",16);
        leave.CustomMinimumSize=new Vector2(0,34);
        action=Line(lines,19,"92dace",true);
        words=Line(lines,22,"fff2da",true);
        answers=new GridContainer{Columns=1};
        stack.AddChild(answers);
        answers.AddThemeConstantOverride("h_separation",10);
        answers.AddThemeConstantOverride("v_separation",6);
        GuiInput+=e=>{
            if(e is InputEventMouseButton {Pressed:true,ButtonIndex:MouseButton.Left}) {
                AcceptEvent();
                if(words.VisibleRatio<1) FinishText();
                else if(canSkip && replies.Count==1) replies[0]();
            }
        };
    }
    void FinishText() {fade?.Kill();words.VisibleRatio=1;}
    internal void Present(Node host,string name,string scene,string motion,string line,string portrait,bool escapable=true) {
        foreach(var n in answers.GetChildren()){answers.RemoveChild(n);n.QueueFree();}
        replies.Clear();canSkip=false;
        leave.Visible=escapable;answers.Hide();
        face.Visible=portrait!="";
        if(face.Visible) face.Texture=(Texture2D)host.Call("dialogue_icon",portrait).AsGodotObject();
        place.Text=scene+"      ";
        speaker.Text=name;
        action.Text=motion;action.Visible=motion.Length>0;
        words.Text=line;words.Visible=line.Length>0;
        FinishText();
        words.VisibleRatio=0;
        fade=CreateTween();
        fade.TweenProperty(words,"visible_ratio",1.0,Math.Clamp(line.Length*.016,.14,1.35));
    }
    internal Button Reply(string title,Action choose,bool advance=false) {
        answers.Show();
        replies.Add(choose);
        canSkip=advance;
        answers.Columns=replies.Count==1?1:2;
        var button=MakeButton(answers,(advance?"":$"{replies.Count}    ")+title,choose);
        if(!advance) button.Alignment=HorizontalAlignment.Left;
        return button;
    }
    internal bool KeyInput(Key key) {
        if(key==Key.Space || key==Key.Enter) {
            if(words.VisibleRatio<1) FinishText();
            else if(canSkip && replies.Count==1) replies[0]();
            return true;
        }
        int i=(int)key-(int)Key.Key1;
        if(i<0 || i>=replies.Count) return false;
        replies[i]();
        return true;
    }
}
