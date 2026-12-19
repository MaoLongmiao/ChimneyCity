using Godot;
using System.Collections.Generic;
namespace ChimneyCity;

// Keep the board's foot anchor stable. Only the skeleton and the selected pixel pose move.
public partial class CrewActor : Node3D
{
    const string GOLD="da9b44", DARK="1c242c";
    static readonly int[] Sides={-1,1};
    static readonly int[] Single={0};
    readonly Dictionary<string,int> joints=new();
    public Sprite3D sprite {get;}=new();
    public Skeleton3D rig {get;}=new();
    public string role {get;private set;}
    public string gun {get;private set;}="";
    public Node3D base_ring {get;set;}
    public Vector3 last {get;set;}
    public float heading {get;set;}
    public float aim {get;set;}
    public float kick {get;set;}
    public float hit {get;set;}
    public float crouched {get;private set;}
    public bool crouch {get;set;}
    public bool dead {get;set;}
    public bool resting {get;set;}
    public bool dog {get;set;}
    public double PIXEL=>.022;
    Node3D art,weapon;
    float clock,phase,moving;
    (int step,bool low,bool aiming,bool back,string item,bool hurt)? previous;

    static Vector3 V(double x,double y,double z)=>new((float)x,(float)y,(float)z);
    Node3D Group(Vector3 p,Node3D parent)=>(Node3D)art.Call("group",p,parent).AsGodotObject();
    Node3D Part(Node3D a,Vector3 pos,Vector3 size,string color,string kind,bool lit=false)=>
        (Node3D)art.Call("part",a,pos,size,color,kind,lit).AsGodotObject();
    Node3D Box(Node3D a,double x,double y,double z,double w,double h,double d,string c)=>
        Part(a,V(x,y,z),V(w,h,d),c,"box");
    void Ball(Node3D a,double x,double y,double z,double w,double h,double d,string c,bool lit=false)=>
        Part(a,V(x,y,z),V(w,h,d),c,"ball",lit);
    void Cyl(Node3D a,double x,double y,double z,double d,double h,string c)=>
        Part(a,V(x,y,z),V(d,h,d),c,"tube");
    void Tube(Node3D a,double y,double d,double h,string c)=>Cyl(a,0,y,0,d,h,c);
    BoneAttachment3D Bone(string key,string parent,Vector3 p) {
        int i=rig.AddBone(key);
        if(parent.Length>0) rig.SetBoneParent(i,joints[parent]);
        rig.SetBoneRest(i,new Transform3D(Basis.Identity,p));
        rig.SetBonePosePosition(i,p);
        joints.Add(key,i);
        var socket=new BoneAttachment3D();
        rig.AddChild(socket);
        socket.BoneIdx=i;
        return socket;
    }
    public void construct(Node3D factory,string id) {
        art=factory;
        role=id;
        AddChild(rig);
        last=Position;
        clock=Position.X*1.7f;
        heading=id is "thug" or "rifle"?-1.14f:.45f;
        Rotation=V(0,heading,0);
        string c=id switch {
            "主角"=>"146975","otto"=>"be7835","greg"=>"673934","finn"=>"507a42",
            "nurse"=>"e7dcc6","veteran"=>"6a6453","thug"=>"942f23",_=>"6e2630"
        };
        bool brass_arm=id is "greg" or "veteran" or "thug";
        string skin=brass_arm?"b56f48":"d99668";
        Scale=Vector3.One*(id switch {"greg"=>1.06f,"thug"=>1.045f,"finn"=>.92f,"otto"=>.98f,_=>1f});
        var hip=Bone("Pelvis","",V(0,.84,0));
        Ball(hip,0,-.015,0,.48,.32,.35,DARK);
        var body=Bone("Spine","Pelvis",Vector3.Zero);
        Ball(body,0,.27,0,.61,.73,.43,c);
        Tube(body,.09,.51,.12,"512e22");
        Box(body,0,.09,.255,.14,.09,.035,GOLD);
        foreach(int j in Sides) {
            Box(body,.175*j,.32,.17,.075,.47,.06,"583425").RotateZ((float)(-j*.32));
            Box(body,.185*j,.07,.17,.13,.16,.12,"75442c");
            Box(body,.185*j,.09,.235,.13,.025,.025,GOLD);
            if(id is "主角" or "rifle" or "nurse") {
                Box(hip,.19*j,-.13,-.13,.235,.52,.19,c).RotateZ((float)(j*.18));
            }
        }
        Tube(body,.54,.48,.12,id is "主角" or "finn"?"ae3424":DARK);
        var head=Bone("Head","Spine",V(0,.742,0));
        Ball(head,0,0,.02,.426,.46,.392,skin);
        Ball(head,0,.075,-.05,.45,.416,.37,"3f2821");
        Ball(head,0,-.04,.205,.07,.103,.085,skin);
        foreach(int j in Sides) {
            Ball(head,j*.092,.018,.203,.119,.116,.05,DARK);
            Ball(head,j*.092,.02,.226,.077,.073,.03,id=="主角"?"62f4e7":"ffc563",true);
        }
        switch(id) {
            case "主角": case "rifle": {
                Tube(head,.138,.635,.05,DARK);
                Tube(head,.265,.43,.24,c);
                Tube(head,.196,.446,.067,GOLD);
                Tube(head,.393,.461,.03,DARK);
                Box(head,-.23,.35,0,.065,.32,.056,"ec8543").RotateZ((float)(.46));
                break;
            }
            case "otto": {
                Ball(head,0,-.143,.139,.38,.32,.245,"e6d2a2");
                Ball(head,0,.15,0,.51,.32,.5,GOLD);
                Tube(head,.13,.581,.047,"8d4b24");
                Ball(head,0,.21,.247,.17,.17,.095,"ffe58a",true);
                foreach(int j in Sides) {
                    Cyl(body,.139*j,.33,-.261,.202,.62,"94542b");
                    Cyl(body,.139*j,.682,-.261,.1,.1,GOLD);
                }
                break;
            }
            case "finn": case "nurse": {
                Ball(head,0,.065,-.052,.562,.551,.526,c);
                Ball(head,0,.161,.072,.529,.25,.37,c);
                Box(body,0,.27,-.23,.43,.41,.18,"81452c");
                Box(body,0,.34,-.33,.46,.135,.05,GOLD);
                if(id=="nurse") {
                    for(int j=0;j<2;j++) Box(head,0,.18,.26,.046,.158,.04,"a7392c").RotateZ((float)(j*Mathf.Pi/2));
                }
                break;
            }
            default: {
                Ball(head,0,.159,-.03,.46,.253,.44,id=="greg"?"544538":DARK);
                Box(head,0,-.128,.149,.365,.15,.15,brass_arm?GOLD:DARK);
                foreach(int j in Sides) Ball(head,j*.216,-.01,0,.096,.211,.17,GOLD);
                break;
            }
        }
        foreach(int j in Sides) {
            var k=j.ToString();
            var leg=Bone("Hip"+k,"Pelvis",V(.137*j,0,0));
            Ball(leg,0,-.18,0,.23,.452,.249,"33303a");
            var shin=Bone("Knee"+k,"Hip"+k,V(0,-.373,0));
            Tube(shin,-.162,.188,.351,"442e27");
            Tube(shin,-.088,.215,.055,GOLD);
            var boot=Bone("Foot"+k,"Knee"+k,V(0,-.357,0));
            Ball(boot,0,-.02,.053,.228,.184,.365,DARK);
            var arm=Bone("Shoulder"+k,"Spine",V(.315*j,.452,0));
            var metal=brass_arm && j==1;
            Ball(arm,0,-.012,0,metal ? .38:.253,.25,.308,metal?GOLD:c);
            Tube(arm,-.17,.19,.254,metal?DARK:c);
            var fore=Bone("Elbow"+k,"Shoulder"+k,V(0,-.302,0));
            Tube(fore,-.125,metal ? .24:.163,.26,metal?"b0592c":"492e23");
            foreach(double y in new[]{-.024,-.225}) Tube(fore,y,metal ? .264:.18,.048,GOLD);
            Ball(fore,0,-.305,0,.16,.18,.17,DARK);
            if(j==1) weapon=Group(V(0,-.31,0),fore);
        }
        equip(id is "rifle" or "greg"?"长管步枪":"铆钉手枪");
        weapon.Visible=id is not ("nurse" or "veteran" or "thug");
        Animate(0);
        rig.Hide();
        AddChild(sprite);
        sprite.Billboard=BaseMaterial3D.BillboardModeEnum.Enabled;
        sprite.TextureFilter=BaseMaterial3D.TextureFilterEnum.Nearest;
        sprite.PixelSize=(float)PIXEL;
        sprite.Offset=new Vector2(0,31);
        sprite.CastShadow=GeometryInstance3D.ShadowCastingSetting.Off;
        sprite.Shaded=false;
        sprite.AlphaCut=SpriteBase3D.AlphaCutMode.Disabled;
        Cyl(this,0,.018,0,.81,.016,"19202d");
        Frame();
    }
    public void equip(string item) {
        if(item==gun) return;
        gun=item;
        foreach(var old in weapon.GetChildren()) old.QueueFree();
        bool rifle=item is "长管步枪" or "军用步枪", twin=item=="双管霰弹枪";
        double length=rifle ? .81 : twin ? .51 : .31;
        Box(weapon,0,-.058,.046,.138,.297,.134,"854326");
        foreach(int side in twin?Sides:Single) {
            Cyl(weapon,.052*side,-.145-length*.5,.096,.095,length,DARK);
            Cyl(weapon,.052*side,-.13-length,.096,.108,.052,GOLD);
        }
        if(rifle) Cyl(weapon,0,-.32,.192,.079,.28,GOLD);
    }
    public override void _Process(double seconds) {
        if(art==null || dead) return;
        var delta=Position-last;
        last=Position;
        float dt=(float)seconds;
        bool walking=delta.LengthSquared()>.000001f;
        if(walking) {
            heading=Mathf.Atan2(delta.X,delta.Z);
            phase+=Mathf.Min(delta.Length(),.24f)*4.3f;
        }
        Rotation=V(0,Mathf.LerpAngle(Rotation.Y,heading,Mathf.Min(1,dt*17)),0);
        moving=Mathf.MoveToward(moving,walking?1:0,dt*8);
        crouched=Mathf.MoveToward(crouched,crouch || resting?1:0,dt*5);
        clock+=dt;
        Animate(dt);
        Frame();
    }
    void Pose(string key,float x,float y=0,float z=0)=>
        rig.SetBonePoseRotation(joints[key],Quaternion.FromEuler(new Vector3(x,y,z)));
    void Animate(float dt) {
        float low=crouched,sway=Mathf.Sin(phase)*moving;
        rig.SetBonePosePosition(0,V(0,.84-.277*low-.038*Mathf.Abs(sway),-.13*low));
        Pose("Spine",.5f*low+.105f*moving+.024f*Mathf.Sin(clock*2)-kick*.23f-hit*.42f,.09f*sway,-hit*.31f);
        Pose("Head",-.32f*low+.05f*Mathf.Sin(clock*2.4f),.11f*Mathf.Sin(clock*1.5f)*(1-moving));
        foreach(int j in Sides) {
            float swing=sway*j;
            float bend=.082f+.83f*low+.46f*Mathf.Max(0,-Mathf.Cos(phase)*moving*j);
            float step=.53f*swing*(1-low*.4f);
            Pose(j==1?"Hip1":"Hip-1",-bend-step);
            Pose(j==1?"Knee1":"Knee-1",2*bend);
            Pose(j==1?"Foot1":"Foot-1",step-bend);
            float lift=j==1?aim:aim*.76f;
            Pose(j==1?"Shoulder1":"Shoulder-1",Mathf.Lerp(.36f*swing-.23f*low,-1.12f-.15f*kick,lift),-j*.36f*lift,j*.09f);
            float hold=j==1 && weapon.Visible && gun!="铆钉手枪"?1.17f:.34f;
            Pose(j==1?"Elbow1":"Elbow-1",Mathf.Lerp(-hold-.36f*low,-.45f,lift));
        }
        kick=Mathf.Max(0,kick-dt*4);
        hit=Mathf.Max(0,hit-dt*4);
    }
    void Frame() {
        var camera=GetViewport().GetCamera3D();
        float angle=Rotation.Y-(camera?.Rotation.Y??0);
        int step=Mathf.RoundToInt(Mathf.Sin(phase)*moving);
        sprite.FlipH=Mathf.Sin(angle)<-.08f;
        var pose=(step,crouched>.48f,aim>.52f,Mathf.Cos(angle)<-.42f,gun,hit>.56f);
        if(previous!=pose) {
            previous=pose;
            sprite.Texture=(Texture2D)art.Call("pixel_frame",dog?"dog":role,step,pose.Item2,pose.Item3,pose.Item4,gun,pose.Item6).AsGodotObject();
        }
        sprite.Position=V(0,.054+.06*kick,0);
        sprite.Modulate=resting && !crouch?new Color("a3968c"):Colors.White;
    }
    public void set_board(bool active) {
        if(dead) return;
        if(base_ring!=null) base_ring.Visible=!active;
        sprite.NoDepthTest=active;
    }
    public double screen_height()=>1.46*Scale.Y;
    public Vector2 screen_foot(Camera3D cam,double px)=>
        cam.UnprojectPosition(Position)+new Vector2((float)(sprite.Offset.X*PIXEL*Scale.Y*px),0);
}
