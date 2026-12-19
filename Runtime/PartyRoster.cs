using Godot;
namespace ChimneyCity;

// Shared HUD widgets retain the same click, targeting and health-bar behavior.
internal static class PartyRoster
{
    internal static void Refresh(Node host) {
        var hud=host.Get("ui").AsGodotObject();
        var menu=host.Get("menu").AsGodotObject();
        var s=(GameState)host.Get("s").AsGodotObject();
        var roster=(VBoxContainer)hud.Get("roster").AsGodotObject();
        var tactics=host.Get("tactics").AsGodotObject();
        bool battle=host.Get("battle").AsBool();
        bool enemy=battle && tactics.Get("phase").AsBool();
        int current=battle?tactics.Get("idx").AsInt32():host.Get("lead").AsInt32();
        hud.Call("clear",roster);
        roster.AddThemeConstantOverride("separation",6);
        var head=hud.Call("row",roster).AsGodotObject();
        hud.Call("label",head,battle?"行动顺序":"同行队员",18,"ffcf83");
        hud.Call("spacer",head);
        var open=new Button{Text="人物志  P",Flat=true,FocusMode=Control.FocusModeEnum.None,MouseDefaultCursorShape=Control.CursorShape.PointingHand};
        open.AddThemeFontSizeOverride("font_size",17);
        open.AddThemeColorOverride("font_color",new Color("92dfce"));
        open.Pressed+=()=>host.Call("profile",current);
        ((Node)head).AddChild(open);
        for(int j=0;j<s.party.Count;j++) {
            int i=j;
            var m=s.member(i);
            bool active=i==current;
            int hp=s.hp[i].AsInt32(),cap=m["cap"].AsInt32();
            var row=(HBoxContainer)hud.Call("row",roster).AsGodotObject();
            var portrait=new TextureButton {
                TextureNormal=(Texture2D)host.Call("profile_icon",i).AsGodotObject(),
                TextureFilter=CanvasItem.TextureFilterEnum.Nearest,IgnoreTextureSize=true,
                StretchMode=TextureButton.StretchModeEnum.Scale,CustomMinimumSize=new Vector2(68,68),
                TooltipText="右键查看人物志",MouseDefaultCursorShape=Control.CursorShape.PointingHand,
                FocusMode=Control.FocusModeEnum.None
            };
            row.AddChild(portrait);
            portrait.Pressed+=()=>menu.Call("pick",i);
            portrait.GuiInput+=e=>{
                if(e is InputEventMouseButton {Pressed:true,ButtonIndex:MouseButton.Right}) {
                    portrait.AcceptEvent();host.Call("profile",i);
                }
            };
            var col=new VBoxContainer();
            col.AddThemeConstantOverride("separation",2);
            row.AddChild(col);
            string name=s.display_name(i);
            string title=(active && !enemy?"◆ ":"")+name+$"  {hp}/{cap}";
            var button=(Button)hud.Call("button",col,title,Callable.From(()=>{menu.Call("pick",i);})).AsGodotObject();
            button.CustomMinimumSize=new Vector2(185,0);
            button.AddThemeFontSizeOverride("font_size",name.Length>4?16:20);
            button.ClipText=true;
            button.TooltipText="点击选择，战斗中可指定注射血清。右键头像查看人物志。";
            if(active) button.AddThemeStyleboxOverride("normal",(StyleBox)hud.Call("style","23514d","91dfbe").AsGodotObject());
            hud.Call("health",col,hp,cap);
            string info=$"{s.JOBS[m["job"].AsInt32()]}  AC {s.ac(i)}  义体 {m["wear"]}";
            if(battle) {
                if(hp<=0) info="倒地  ·  可救援";
                else if(i<current || enemy) info="已结束";
                else {
                    hud.Call("points",hud.Call("row",col),!active || host.Get("ammo_action").AsBool(),
                        !active || host.Get("healing").AsBool(),active?host.Get("steps").AsInt32():5+s.stat(i,7),true);
                    continue;
                }
            }
            hud.Call("label",col,info,17,active?"92dfce":"bab5a4");
        }
    }
}
