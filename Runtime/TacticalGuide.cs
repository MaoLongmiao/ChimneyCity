using Godot;
using System;
using A=Godot.Collections.Array;
namespace ChimneyCity;

public partial class TacticalGuide : Control
{
    Camera3D camera;
    Control tags;
    readonly System.Collections.Generic.List<Rect2> avoid=new();
    Vector2I[] path=Array.Empty<Vector2I>();
    CrewActor source,victim;
    float cutoff=1,flight;
    bool pinned,impact,hit;
    string label="";
    Color line;
    static readonly Color Shadow=new("07151ee8"),Green=new("6efad0"),Amber=new("ffc565"),Red=new("ff675d");
    public string Status {get;private set;}="";
    public int Steps=>Math.Max(0,path.Length-1);
    public void Attach(Camera3D cam,Control nameplates) {
        tags=nameplates;
        camera=cam;
        SetAnchorsAndOffsetsPreset(LayoutPreset.FullRect);
        MouseFilter=MouseFilterEnum.Ignore;
    }
    public void ResetGuide() {
        path=Array.Empty<Vector2I>();
        source=victim=null;
        Status=label="";
        pinned=impact=false;flight=0;
        QueueRedraw();
    }
    public void Route(Vector2I from,A cells,bool locked) {
        ResetGuide();
        pinned=locked;
        path=new Vector2I[cells.Count+1];
        path[0]=from;
        for(int i=0;i<cells.Count;i++) path[i+1]=cells[i].AsVector2I();
        line=locked?new Color("8bfaff"):new Color("cafce6");
    }
    public string AimAt(CrewActor actor,CrewActor target,Vector2I from,Vector2I to,double range,string name,string disabled,bool locked) {
        ResetGuide();
        pinned=locked;source=actor;victim=target;
        double distance=from.DistanceTo(to);
        int blocked=Rules.Obstruction(from.X+from.Y*100,to.X+to.Y*100);
        bool far=distance>range+.01;
        cutoff=blocked>0?blocked/32f:1;
        if(far) cutoff=Mathf.Min(cutoff,(float)(range/distance));
        Status=blocked>0?(far?"遮挡 · 超距":"视线被遮挡"):far?"超出射程":disabled.Length>0?disabled:"可以射击";
        line=blocked>0?Red:far || disabled.Length>0?Amber:Green;
        label=$"{name}   {distance:0.#} / {range:0.#} 格   ·   {Status}";
        return Status;
    }
    public void Fire(CrewActor actor,CrewActor target,bool success) {
        ResetGuide();
        source=actor;victim=target;
        flight=.48f;impact=true;hit=success;
        line=success?new Color("fff3a4"):new Color("fdb287");
    }
    public override void _Process(double delta) {
        if(impact && (flight-=(float)delta)<=0) ResetGuide();
        if(path.Length>0 || source!=null) QueueRedraw();
    }
    Vector2 Ground(Vector2I p)=>camera.UnprojectPosition(new Vector3(p.X,.19f,p.Y));
    Vector2 Chest(CrewActor actor) {
        double px=Size.Y/camera.Size;
        return actor.screen_foot(camera,px)-Vector2.Down*(float)(actor.screen_height()*px*.57);
    }
    void Stroke(Vector2 a,Vector2 b,Color color,float width) {
        DrawLine(a,b,Shadow,width+3,true);
        DrawLine(a,b,color,width,true);
    }
    void Dashes(Vector2 a,Vector2 b,Color color,float width) {
        var dir=(b-a).Normalized();
        float len=a.DistanceTo(b);
        for(float j=0;j<len;j+=16) Stroke(a+dir*j,a+dir*Mathf.Min(len,j+10),color,width);
    }
    void Ring(Vector2 center,float r,Color color) {
        DrawArc(center,r,0,Mathf.Tau,52,Shadow,6,true);
        DrawArc(center,r,0,Mathf.Tau,52,color,3,true);
    }
    void Reticle(Vector2 at,Color color) {
        Ring(at,17,color);
        for(int i=0;i<4;i++) {
            var d=Vector2.Right.Rotated(i*Mathf.Pi*.5f);
            Stroke(at+d*12,at+d*24,color,2);
        }
    }
    // Try either side of the ray before falling back to the status in the header.
    bool Caption(Vector2 a,Vector2 b,Vector2 size,out Vector2 anchor) {
        avoid.Clear();
        foreach(var child in GetParent().GetChildren())
            if(child is PanelContainer panel && panel.Visible) avoid.Add(panel.GetGlobalRect().Grow(5));
        foreach(var child in tags.GetChildren())
            if(child is Control tag && tag.Visible) avoid.Add(tag.GetGlobalRect().Grow(5));
        foreach(var point in new[]{a,b}) avoid.Add(new Rect2(point-new Vector2(40,67),new Vector2(80,140)));
        var mid=a.Lerp(b,.5f);
        var normal=(b-a).Normalized().Orthogonal();
        var offset=normal*(Mathf.Abs(normal.X)*size.X*.5f+Mathf.Abs(normal.Y)*size.Y*.5f+23);
        foreach(var delta in new[]{offset,-offset,Vector2.Up*90,Vector2.Down*90,Vector2.Up*145,Vector2.Down*145}) {
            anchor=(mid+delta-size*.5f).Clamp(Vector2.One*8,Size-size-Vector2.One*8);
            var rect=new Rect2(anchor,size);
            bool clear=true;
            foreach(var item in avoid) if(rect.Intersects(item)) {clear=false;break;}
            if(!clear) continue;
            for(int i=1;i<16;i++) if(rect.Grow(10).HasPoint(a.Lerp(b,i/16f))) {clear=false;break;}
            if(clear) return true;
        }
        anchor=Vector2.Zero;
        return false;
    }
    public override void _Draw() {
        for(int i=1;i<path.Length;i++) {
            var a=Ground(path[i-1]);var b=Ground(path[i]);
            Stroke(a,b,line,pinned?5:2.5f);
            var dir=(b-a).Normalized();
            var mid=(a+b)*.5f+dir*4;
            var perp=new Vector2(-dir.Y,dir.X);
            foreach(int k in new[]{1,-1}) Stroke(mid,mid-dir*8+perp*k*5,line,2.5f);
            if(i==path.Length-1) Ring(b,pinned?13:9,line);
        }
        if(!IsInstanceValid(source) || !IsInstanceValid(victim)) return;
        var start=Chest(source);var target=Chest(victim);
        var delta=target-start;
        var dirShot=delta.Normalized();
        start+=dirShot*Mathf.Min(delta.Length()*.18f,24);
        if(impact) {
            var end=hit?target:target+Vector2.Up*45;
            Stroke(start,end,line,2.5f);
            DrawCircle(start.Lerp(end,Mathf.Clamp((.48f-flight)/.09f,0,1)),5,line);
            if(hit) Ring(target,12+(.48f-flight)*28,line);
            return;
        }
        var stop=Chest(source).Lerp(target,cutoff);
        if(pinned) Stroke(start,stop,line,3);
        else Dashes(start,stop,line,2.5f);
        if(cutoff<1) {
            Dashes(stop,target,new Color("e0d0c1a0"),1.5f);
            Stroke(stop-new Vector2(8,8),stop+new Vector2(8,8),line,4);
            Stroke(stop-new Vector2(8,-8),stop+new Vector2(8,-8),line,4);
        }
        Reticle(target,line);
        var font=GetThemeDefaultFont();
        var size=font.GetStringSize(label,HorizontalAlignment.Left,-1,17)+new Vector2(22,12);
        if(!Caption(Chest(source),target,size,out var anchor)) return;
        var rect=new Rect2(anchor,size);
        DrawRect(rect,Shadow);
        DrawRect(rect,line,false,1);
        DrawString(font,anchor+new Vector2(11,6+font.GetAscent(17)),label,HorizontalAlignment.Left,-1,17,line);
    }
}
