using Godot;
using System;
using System.Collections.Generic;
using static Godot.Control;
namespace ChimneyCity;

public partial class CharacterBook : CenterContainer
{
    const string Gold="f4c985",Teal="84dfcb",Paper="f4ebd7",Muted="adbfbe",Line="355155";
    readonly Dossiers library=Dossiers.Instance;
    List<Entry> pages;
    Node game;
    GameState state;
    Control standard;
    int selected,filter=-1;
    string chosen="",notice="";
    public int Selected=>selected;
    public string Subject=>pages[selected].Id;
    public string Biography=>string.Join("\n",pages[selected].Notes);
    public string DisplayName=>pages[selected].Name;
    public void Attach(Node host,Control original) {
        game=host;
        standard=original;
        SetAnchorsAndOffsetsPreset(LayoutPreset.FullRect);
        Hide();
    }
    public void RefreshRoster()=>PartyRoster.Refresh(game);
    public void OpenPage(int index) {
        OpenInventory(index,-1,"");
    }
    public void OpenInventory(int index,int slot,string item,string message="") {
        filter=slot;chosen=item;notice=message;
        state=(GameState)game.Get("s").AsGodotObject();
        pages=library.Read(state);
        selected=Math.Clamp(index,0,pages.Count-1);
        standard.Hide();
        GetParent<Control>().Show();
        Show();
        Render();
    }
    public void Dismiss() {
        Hide();
        standard.Show();
    }
    public void Cycle(int delta)=>OpenPage((selected+delta+pages.Count)%pages.Count);
    public void Equipment() {
        if(pages[selected].Index<0) return;
        OpenPage(selected);
    }
    static T Add<T>(Control parent,T c) where T:Control { parent.AddChild(c);return c; }
    static StyleBoxFlat Style(string bg,string stroke,int pad=0) {
        var box=new StyleBoxFlat{BgColor=new Color(bg),BorderColor=new Color(stroke)};
        box.SetBorderWidthAll(1);box.SetCornerRadiusAll(6);box.SetContentMarginAll(pad);
        return box;
    }
    static VBoxContainer Stack(Control parent,int gap=8) {
        var col=Add(parent,new VBoxContainer());
        col.AddThemeConstantOverride("separation",gap);
        return col;
    }
    static HBoxContainer Row(Control parent,int gap=10) {
        var row=Add(parent,new HBoxContainer());
        row.AddThemeConstantOverride("separation",gap);
        return row;
    }
    static void Space(Control parent)=>Add(parent,new Control{SizeFlagsHorizontal=SizeFlags.ExpandFill,SizeFlagsVertical=SizeFlags.ExpandFill});
    static Label Text(Control parent,string value,int size=18,string color=Paper,bool wrap=false) {
        var label=Add(parent,new Label{Text=value});
        label.AddThemeFontSizeOverride("font_size",size);
        label.AddThemeColorOverride("font_color",new Color(color));
        if(wrap) {
            label.AutowrapMode=TextServer.AutowrapMode.WordSmart;
            label.AddThemeConstantOverride("line_spacing",5);
        }
        return label;
    }
    static Button Link(Control parent,string title,Action run,bool lit=false) {
        var b=Add(parent,new Button{Text=title,FocusMode=FocusModeEnum.None,MouseDefaultCursorShape=CursorShape.PointingHand});
        b.AddThemeFontSizeOverride("font_size",19);
        b.AddThemeColorOverride("font_color",new Color(lit?"ffda94":Paper));
        b.AddThemeStyleboxOverride("normal",Style(lit?"413327":"192d35",lit?"ddad64":Line,8));
        b.AddThemeStyleboxOverride("hover",Style("28514e",Teal,8));
        b.AddThemeStyleboxOverride("pressed",Style("513b24",Gold,8));
        b.Pressed+=run;
        return b;
    }
    static void Rule(Control parent)=>Add(parent,new ColorRect{Color=new Color(Line),CustomMinimumSize=new Vector2(1,1)});
    static VBoxContainer Panel(Control parent,int width,string bg,int padding=16) {
        var panel=Add(parent,new PanelContainer{CustomMinimumSize=new Vector2(width,0)});
        panel.AddThemeStyleboxOverride("panel",Style(bg,Line,padding));
        return Stack(panel,9);
    }
    static VBoxContainer Scroll(Control parent,int gap) {
        var scroll=Add(parent,new ScrollContainer{SizeFlagsVertical=SizeFlags.ExpandFill,HorizontalScrollMode=ScrollContainer.ScrollMode.Disabled});
        var stack=Stack(scroll,gap);
        stack.SizeFlagsHorizontal=SizeFlags.ExpandFill;
        return stack;
    }
    void Render() {
        foreach(var n in GetChildren()) {RemoveChild(n);n.QueueFree();}
        var outer=Add(this,new PanelContainer());
        outer.AddThemeStyleboxOverride("panel",Style("09161dfd","b49058",18));
        var body=Stack(outer,14);
        var head=Row(body);
        Text(head,selected<state.party.Count?"人物志与装备":"人物志",26,Gold);
        Text(head,"  /  铆钉街手记",18,Muted);
        Space(head);
        Text(head,"←  →   翻页     ·     P / I   收起    ",17,Muted);
        Link(head,"  关闭  ×  ",()=>game.Call("close"));
        var tabs=Row(body,8);
        int count=state.party.Count;
        bool npc=selected>=count;
        Link(tabs,npc?"‹   同行队员":"街坊与故人   ›",()=>OpenPage(npc?0:count));
        for(int j=npc?count:0;j<(npc?pages.Count:count);j++) {
            int i=j;
            var b=Link(tabs,pages[i].Name,()=>OpenPage(i),selected==i);
            b.SizeFlagsHorizontal=SizeFlags.ExpandFill;
        }
        var page=pages[selected];
        var row=Row(body,14);
        row.CustomMinimumSize=new Vector2(0,550);
        if(npc) {
            var article=Panel(row,1000,"13252c",32);
            Text(article,page.Name,32,Gold);
            BiographyPage(page,article);
        } else {
            var left=Panel(row,630,"10252c");
            var right=Panel(row,504,"101f29",18);
            Member(page,left,right);
            BiographyPage(page,right);
        }
    }
    void BiographyPage(Entry page,Control right) {
        var caption=Row(right);
        Text(caption,"传记",22,Gold);Space(caption);
        Text(caption,"第  "+(selected+1).ToString("00")+"  /  "+pages.Count.ToString("00")+"  页",16,Muted);
        Link(caption," 上一页 ",()=>Cycle(-1));Link(caption," 下一页 ",()=>Cycle(1));
        Rule(right);
        var prose=Scroll(right,12);
        if(page.Quote.Length>0) {
            Text(prose,"「"+page.Quote+"」",20,Teal,true);
            Text(prose,"—— "+page.Name,16,Muted).HorizontalAlignment=HorizontalAlignment.Right;
        }
        foreach(string note in page.Notes) Text(prose,note,page.Index<0?22:19,Paper,true);
    }
    void Illustration(Control parent,Entry page,string weapon="") {
        var plate=Add(parent,new Control{CustomMinimumSize=new Vector2(234,224),SizeFlagsVertical=SizeFlags.ExpandFill});
        plate.Draw+=()=>{
            var center=plate.Size/2;
            for(int n=0;n<3;n++) plate.DrawArc(center,83+n*8,0,Mathf.Tau,120,new Color(n==2?"816941":"365655"),1,true);
            for(int n=0;n<60;n++) {
                var dir=Vector2.Up.Rotated(n*Mathf.Tau/60);
                plate.DrawLine(center+dir*92,center+dir*(n%5==0?105:97),new Color(n%5==0?Gold:"567676"),n%5==0?2:1);
            }
            {
                var image=(Texture2D)game.Call("profile_art",page.Id,weapon).AsGodotObject();
                var size=image.GetSize()*3.35f;
                plate.TextureFilter=TextureFilterEnum.Nearest;
                plate.DrawTextureRect(image,new Rect2(center-size/2,size),false);
            }
        };
    }
    void EditSignature(Control names) {
        foreach(var child in names.GetChildren()) {names.RemoveChild(child);child.QueueFree();}
        var input=Add(names,new LineEdit {
            Name="Signature",MaxLength=6,PlaceholderText="最多六个字",SizeFlagsHorizontal=SizeFlags.ExpandFill,
            Text=state.flags.ContainsKey("hero.name")?DisplayName:"",CustomMinimumSize=new Vector2(118,0)
        });
        input.AddThemeFontSizeOverride("font_size",18);
        void Sign(string name) {
            if(string.IsNullOrWhiteSpace(name)) state.flags.Remove("hero.name");
            else state.flags["hero.name"]=name.Trim();
            game.Call("refresh");
            OpenPage(0);
        }
        input.TextSubmitted+=Sign;
        Link(names,"确定",()=>Sign(input.Text));
        Link(names,"取消",()=>OpenPage(0));
        input.GrabFocus();
        input.SelectAll();
    }
    void Member(Entry p,Control left,Control mid) {
        int i=p.Index;
        var m=state.member(i);
        var gear=m["gear"].AsGodotArray();
        int job=m["job"].AsInt32(),hp=state.hp[i].AsInt32(),max=m["cap"].AsInt32();
        int ammo=m["ammo"].AsInt32(),wear=m["wear"].AsInt32();
        var tactics=game.Get("tactics").AsGodotObject();
        bool battle=game.Get("battle").AsBool();
        int turn=tactics.Get("idx").AsInt32();
        bool passed=battle && (tactics.Get("phase").AsBool() || i<turn);
        bool active=battle && !passed && i==turn;
        bool ready=!passed && hp>0;
        bool action=ready && (!active || game.Get("ammo_action").AsBool());
        bool bonus=ready && (!active || game.Get("healing").AsBool());
        int steps=!ready?0:active?game.Get("steps").AsInt32():5+state.stat(i,7);
        int ac=state.ac(i)+(battle && tactics.Get("defended").AsGodotDictionary().ContainsKey(i)?3:0);
        string gun=gear[0].AsString();
        bool locked=battle && (!active || !bonus);
        var names=Row(left);
        if(i==0 && !battle) {
            var rename=Link(names,p.Name+"  ·  署名",()=>EditSignature(names));
            rename.TooltipText="改写手记上的名字，下次存档时保留";
        } else Text(names,p.Name,26);
        Text(names," /  "+state.JOBS[job].AsString(),20,Gold);
        Space(names);Text(names,p.Role,18,Teal);
        var rack=Row(left,8);
        rack.CustomMinimumSize=new Vector2(0,226);
        void Slots(int first) {
            var column=Stack(rack,10);
            column.SizeFlagsHorizontal=SizeFlags.ExpandFill;
            for(int k=first;k<first+2;k++) {
                int slot=k;
                string item=gear[k].AsString();
                var button=Link(column,"",()=>game.Get("menu").AsGodotObject().Call("select_slot",i,slot),filter==k);
                button.Name="Gear"+k;
                button.CustomMinimumSize=new Vector2(160,108);
                button.TooltipText=state.SLOTS[k].AsString()+"   "+state.describe(item)+"\n点击查看可替换装备";
                var group=Stack(button,4);
                group.SetAnchorsAndOffsetsPreset(LayoutPreset.FullRect);
                group.OffsetTop=9;group.OffsetLeft=10;group.OffsetRight=-8;
                group.MouseFilter=MouseFilterEnum.Ignore;
                Text(group,state.SLOTS[k]+"     ›",16,Gold);
                Text(group,item==""?"未装备":item,20,item==""?Muted:Paper);
                string detail=item==""?"点击选择":k<2?WeaponSummary(item):state.describe(item).Replace("护甲 0  移动 0  ","");
                Text(group,detail,15,Teal);
                foreach(Control child in group.GetChildren()) child.MouseFilter=MouseFilterEnum.Ignore;
            }
        }
        Slots(0);
        Illustration(rack,p,gun);
        Slots(2);
        Rule(left);
        var filters=Row(left,6);
        Text(filters,"行囊",20,Gold);
        for(int k=-1;k<4;k++) {
            int slot=k;
            var option=Link(filters,k<0?"全部":state.SLOTS[k].AsString(),()=>OpenInventory(i,slot,""),filter==k);
            option.AddThemeFontSizeOverride("font_size",16);
        }
        Space(filters);
        Text(filters,(state.items.TryGetValue("克朗",out var coins)?coins.AsInt32():0)+" 克朗",16,Gold);
        var inventory=Scroll(left,5);
        var grid=Add(inventory,new GridContainer{Columns=3});
        foreach(var key in state.items.Keys) {
            string item=key.AsString();
            if(filter>=0 && (!state.KIT.ContainsKey(item) || state.KIT[item].AsGodotArray()[0].AsInt32()!=filter)) continue;
            var b=Link(grid,item+"  ×"+state.items[key],()=>OpenInventory(i,filter,item),chosen==item);
            b.CustomMinimumSize=new Vector2(184,0);
            b.AddThemeFontSizeOverride("font_size",17);
            b.TooltipText=state.describe(item);
        }
        if(grid.GetChildCount()==0) Text(inventory,"行囊里没有可替换的物品。",17,Muted);
        var bottom=Row(left,7);
        var info=Stack(bottom,2);info.SizeFlagsHorizontal=SizeFlags.ExpandFill;
        if(chosen!="") {
            Text(info,chosen+"   "+state.describe(chosen),16,Teal,true);
            if(state.KIT.ContainsKey(chosen)) {
                int slot=state.KIT[chosen].AsGodotArray()[0].AsInt32();
                string current=gear[slot].AsString();
                Text(info,"当前  "+current+"   "+state.describe(current),16,Muted,true);
                if(!locked && chosen!=current) Link(bottom,battle?"换装消耗一次附赠":"装备到 "+p.Name,()=>Change(i,chosen,slot));
            }
        } else {
            Text(info,notice!=""?notice:filter>=0?"当前  "+gear[filter]+"   "+state.describe(gear[filter].AsString()):"点击立绘两侧的装备，或从行囊中挑选物品。",17,Teal,true);
        }
        if(!locked && filter>=2 && gear[filter].AsString()!="") Link(bottom,"卸下",()=>Change(i,"",filter));
        if(battle) Text(left,locked?"仅当前行动者可换装，需保留一次附赠动作。":"战斗换装会消耗一次附赠动作。",16,Gold);
        var hpRow=Row(mid);
        Text(hpRow,hp<=0?"倒地 · 可救援":$"生命   {hp} / {max}",21,"ff9c8c");
        Space(hpRow);Text(hpRow,$"护甲  {ac}     义体  {wear}%",19,wear<30?"ff8269":Paper);
        var bar=Add(mid,new ProgressBar{ShowPercentage=false,MaxValue=max,Value=hp,CustomMinimumSize=new Vector2(0,12)});
        bar.AddThemeStyleboxOverride("background",Style("43232b","804142"));
        bar.AddThemeStyleboxOverride("fill",Style("ec5048","ff9986"));
        var points=Row(mid,14);
        Text(points,action?"◆ 行动 1":"◇ 行动 0",18,action?"67f692":Muted);
        Text(points,bonus?"● 附赠 1":"○ 附赠 0",18,bonus?"ffae50":Muted);
        Text(points,$"移动 {steps} 格",18,"56ceff");
        Space(points);
        Text(points,m["jam"].AsBool()?"卡壳":$"弹药 {ammo}/{Rules.equipment[gun][4]}",18,"d4abff");
        Rule(mid);
        var skill=Row(mid);
        Text(skill,"战技   /   "+state.SKILLS[job],20,Gold);
        Space(skill);
        int relation=GameState.RelationshipSlot(p.Id);
        if(relation>=0) Text(skill,"关系  "+state.flags["rep"].AsGodotArray()[relation].AsInt32().ToString("+0;-0;0"),17,Teal);
        Text(mid,Dossiers.Technique(state,i).Replace("\n","   "),17,Paper,true);
        Text(mid,"疾行 +5 格   ·   防守 +3 护甲   ·   瞄准 +3 命中",16,Muted);
        Text(mid,"装填 / 排障   ·   血清恢复 15 生命，可救援",16,Muted);
        Rule(mid);
    }
    static string WeaponSummary(string name) {
        var w=Rules.equipment[name];
        return $"{w[3]+1}–{w[3]+w[2]}  /  {w[1]} 格";
    }
    void Change(int i,string name,int slot)=>game.Get("menu").AsGodotObject().Call("change",i,name,slot);
}
