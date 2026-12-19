using System;
using System.Collections.Generic;
using Godot;
using D=Godot.Collections.Dictionary;
namespace ChimneyCity;

public partial class SaveBrowser : CenterContainer
{
    const int Count=9;
    const string Paper="faedd7",Gold="ffcf82",Mint="91dfce",Muted="aec2c9";
    Node game;
    Control standard;
    ColorRect modal;
    GameState state;
    bool saving,fromTitle;
    int selected=-1,confirm=-1;
    string message="";
    readonly List<Slot> cards=new();
    record Slot(string Path,bool Used,bool Valid,string Place,string Hero,string Time,string Info,bool Backup);
    public void Attach(Node host) {
        game=host;
        modal=GetParent<ColorRect>();
        standard=modal.GetChild<Control>(0);
        SetAnchorsAndOffsetsPreset(LayoutPreset.FullRect);
        Hide();
    }
    public static string PathFor(string basePath,int index) {
        if(index<0 || index>=Count) throw new ArgumentOutOfRangeException(nameof(index));
        if(index==0) return basePath;
        var stem=basePath.EndsWith(".save",StringComparison.Ordinal)?basePath[..^5]:basePath;
        return $"{stem}.slot{index+1:00}.save";
    }
    public void Open(bool write) {
        fromTitle=game.Get("creating").AsBool();
        if(game.Get("busy").AsBool() || game.Get("battle").AsBool() || write && fromTitle) return;
        state=(GameState)game.Get("s").AsGodotObject();
        selected=confirm=-1;
        message="";
        saving=write;
        standard.Hide();modal.Show();Show();
        ReadCards();
        Render();
    }
    void ReadCards() {
        cards.Clear();
        for(int i=0;i<Count;i++) {
            string path=PathFor(state.save_path,i);
            bool used=FileAccess.FileExists(path)||FileAccess.FileExists(path+".bak");
            var empty=new Slot(path,used,false,used?"存档无法读取":"空白栏位","","","",false);
            if(!used) {cards.Add(empty);continue;}
            try {
                var data=state.World.ReadSave(path);
                if(data.Count==0) {cards.Add(empty);continue;}
                string area=data["area"].AsString();
                var flags=data["flags"].AsGodotDictionary();
                var party=data["party"].AsGodotArray();
                bool backup=data.ContainsKey("recovered");
                string name=flags.TryGetValue("hero.name",out var n)?n.AsString():party[0].AsString();
                int job=flags.TryGetValue("job",out var j)?j.AsInt32():0;
                string place=state.World.LoadMap(area)["title"].AsString();
                long modified=(long)FileAccess.GetModifiedTime(path+(backup?".bak":""));
                string when=DateTimeOffset.FromUnixTimeSeconds(modified).LocalDateTime.ToString("yyyy-MM-dd   HH:mm:ss");
                string status=flags.ContainsKey("ending")?"已通关":$"{party.Count} 人同行";
                cards.Add(new Slot(path,true,true,place,name+"  ·  "+state.JOBS[job],when,status,backup));
            } catch(Exception) { cards.Add(empty); }
        }
    }
    public void CloseBrowser() {
        Hide();standard.Show();
        if(!fromTitle) game.Call("close");
    }
    public override void _Input(InputEvent input) {
        if(!IsVisibleInTree() || input is not InputEventKey {Pressed:true,Echo:false} k) return;
        if(k.Keycode==Key.Escape) {
            if(confirm>=0) {confirm=-1;Render();}
            else CloseBrowser();
        } else if(k.Keycode==Key.F2) game.Get("ui").AsGodotObject().Call("toggle_scale");
        else if(k.Keycode>=Key.Key1 && k.Keycode<=Key.Key9) SelectSlot((int)k.Keycode-(int)Key.Key1);
        GetViewport().SetInputAsHandled();
    }
    public void SelectSlot(int index) {
        if(!IsVisibleInTree() || index<0 || index>=cards.Count) return;
        if(!saving && !cards[index].Valid) return;
        selected=index;confirm=-1;message="";
        Render();
    }
    public void ApplySelection() {
        if(!IsVisibleInTree() || selected<0 || game.Get("busy").AsBool() || game.Get("battle").AsBool()) return;
        var card=cards[selected];
        bool exists=FileAccess.FileExists(card.Path)||FileAccess.FileExists(card.Path+".bak");
        if((saving?exists:!fromTitle) && confirm!=selected) {
            confirm=selected;
            Render();
            return;
        }
        confirm=-1;
        if(saving) {
            if(game.Get("route").AsGodotArray().Count!=0) {message="请在队伍停下后存档。";Render();return;}
            if(!state.write(card.Path)) {message="写入失败，原有进度已保留。";Render();return;}
            message=$"已保存到第 {selected+1:00} 格。";
            game.Call("record",message,"探索");
            ReadCards();
            Render();
        } else {
            var fresh=state.World.NewState();
            fresh.save_path=state.save_path;
            try {
                if(!fresh.read_save(card.Path)) {message="未找到有效存档。";Render();return;}
            } catch(Exception) {message="无法读取这一格，当前进度已保留。";Render();return;}
            Hide();standard.Show();modal.Hide();
            game.Call("resume_slot",fresh,selected+1);
        }
    }
    static StyleBoxFlat Skin(string bg,string edge,int pad) {
        var s=new StyleBoxFlat{BgColor=new Color(bg),BorderColor=new Color(edge)};
        s.SetCornerRadiusAll(7);s.SetBorderWidthAll(1);s.SetContentMarginAll(pad);
        return s;
    }
    static T Add<T>(Control parent,T child) where T:Control {parent.AddChild(child);return child;}
    static Label Line(Control parent,string value,int size,string color) {
        var label=Add(parent,new Label {Text=value,MouseFilter=MouseFilterEnum.Ignore});
        label.AddThemeFontSizeOverride("font_size",size);label.AddThemeColorOverride("font_color",new Color(color));
        return label;
    }
    static void Gap(Control p)=>Add(p,new Control{SizeFlagsHorizontal=SizeFlags.ExpandFill,MouseFilter=MouseFilterEnum.Ignore});
    static Button ButtonFor(Control p,string label,Action action,bool active=false) {
        var b=Add(p,new Button {Text=label,FocusMode=FocusModeEnum.None,MouseDefaultCursorShape=CursorShape.PointingHand});
        b.AddThemeFontSizeOverride("font_size",19);
        b.AddThemeColorOverride("font_color",new Color(active?Gold:Paper));
        b.AddThemeStyleboxOverride("normal",Skin(active?"493425":"192e39",active?"e1b060":"49636b",9));
        b.AddThemeStyleboxOverride("hover",Skin("28504e","8bd5bc",9));
        b.AddThemeStyleboxOverride("pressed",Skin("533b26",Gold,9));
        b.AddThemeStyleboxOverride("disabled",Skin("0e1b24","263b46",9));
        b.Pressed+=action;return b;
    }
    void Render() {
        foreach(var child in GetChildren()) {RemoveChild(child);child.QueueFree();}
        var panel=Add(this,new PanelContainer());
        panel.AddThemeStyleboxOverride("panel",Skin("091720fc","b38d54",24));
        var body=Add(panel,new VBoxContainer());body.AddThemeConstantOverride("separation",14);
        var top=Add(body,new HBoxContainer());top.AddThemeConstantOverride("separation",12);
        Line(top,saving?"保存进度":"读取进度",29,Gold);
        string group=state.save_path.Contains("barracks")?"兵营试玩":state.save_path.Contains("training")?"战斗练习":"主线冒险";
        Line(top,"  /  "+group,19,Muted);
        Gap(top);
        if(!fromTitle) {
            ButtonFor(top,"  存档  ",()=>Open(true),saving);
            ButtonFor(top,"  读档  ",()=>Open(false),!saving);
        }
        ButtonFor(top,"  关闭  ×  ",CloseBrowser);
        Line(body,"选择一个栏位    ·    数字键 1–9 选择    ·    Esc 返回",17,Muted);
        var grid=Add(body,new GridContainer{Columns=3});
        grid.AddThemeConstantOverride("h_separation",12);grid.AddThemeConstantOverride("v_separation",12);
        for(int i=0;i<Count;i++) {
            int index=i;
            var slot=cards[i];
            var b=ButtonFor(grid,"",()=>SelectSlot(index),selected==i);
            b.Name="Slot"+(i+1);
            b.Disabled=!saving && !slot.Valid;
            b.CustomMinimumSize=new Vector2(346,150);
            var col=Add(b,new VBoxContainer{MouseFilter=MouseFilterEnum.Ignore});
            col.SetAnchorsAndOffsetsPreset(LayoutPreset.FullRect);
            col.OffsetLeft=16;col.OffsetRight=-16;col.OffsetTop=11;col.OffsetBottom=-9;
            col.AddThemeConstantOverride("separation",5);
            var strip=Add(col,new HBoxContainer{MouseFilter=MouseFilterEnum.Ignore});
            Line(strip,$"存档  {i+1:00}",17,selected==i?Gold:Mint);
            Gap(strip);
            Line(strip,slot.Backup?"从备份恢复":slot.Info,16,slot.Backup?Gold:Muted);
            Line(col,slot.Place,22,slot.Valid?Paper:Muted);
            Line(col,slot.Hero,18,Paper);
            Line(col,slot.Time,16,Muted);
        }
        var footer=Add(body,new HBoxContainer());footer.AddThemeConstantOverride("separation",12);
        bool warning=confirm>=0;
        var hint=warning?(saving?$"将覆盖第 {selected+1:00} 格，上一份有效存档会保留为备份。":"读档后会丢失尚未保存的进度。"):
            message!=""?message:saving?"每格独立保存，已有的旧存档在第 01 格。":"只显示本模式的存档。";
        Line(footer,hint,18,warning?Gold:Mint);
        Gap(footer);
        if(warning) ButtonFor(footer,"  取消  ",()=>{confirm=-1;Render();});
        var apply=ButtonFor(footer,warning?(saving?"  确认覆盖  ":"  确认读取  "):(saving?"  保存到此处  ":"  读取此存档  "),ApplySelection,true);
        apply.Disabled=selected<0;
    }
}
