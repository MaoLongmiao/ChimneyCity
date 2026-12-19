using Godot;
using System.Collections.Generic;
namespace ChimneyCity;

// Funeral register, pit lamp and covered bier. No imported textures required.
public partial class Memorial : Node3D
{
    readonly Dictionary<string,StandardMaterial3D> materials=new();
    readonly List<MeshInstance3D> flames=new();
    Label3D inscription;
    OmniLight3D glow;
    Node3D token;
    double age;

    MeshInstance3D Part(Vector3 pos,Vector3 size,string color,bool round=false,bool lit=false) {
        var mesh=new MeshInstance3D();
        mesh.Mesh=round ? new CylinderMesh {TopRadius=size.X*.5f,BottomRadius=size.X*.5f,Height=size.Y,RadialSegments=12}
                        : new BoxMesh {Size=size};
        var key=color+lit;
        if(!materials.TryGetValue(key,out var mat)) {
            mat=new StandardMaterial3D { AlbedoColor=new Color(color),Roughness=.7f };
            if(lit) { mat.EmissionEnabled=true; mat.Emission=new Color(color);mat.EmissionEnergyMultiplier=2.3f; }
            materials.Add(key,mat);
        }
        mesh.MaterialOverride=mat;
        AddChild(mesh); mesh.Position=pos;
        return mesh;
    }
    public override void _Ready() {
        const string brass="bf833e", ink="152731", oak="512e26";
        Part(new(0,.12f,0),new(1.95f,.24f,1.54f),oak);
        Part(new(0,.27f,0),new(1.88f,.08f,1.45f),brass);
        Part(new(0,.49f,0),new(1.75f,.38f,1.34f),ink);
        Part(new(0,.71f,0),new(1.95f,.10f,1.52f),oak);
        Part(new(0,.78f,0),new(1.82f,.045f,1.44f),"e5d8ad");
        var plaque=Part(new(0,1.49f,-.34f),new(1.07f,1.52f,.18f),brass);
        plaque.RotationDegrees=new(-16,0,0);
        Part(new(0,1.5f,-.235f),new(.96f,1.4f,.08f),ink).Rotation=plaque.Rotation;
        inscription=new Label3D{Font=new SystemFont{FontNames=["Microsoft YaHei","SimHei"]},FontSize=58,PixelSize=.0047f,
            Modulate=new Color("ffdf94"),OutlineSize=6,Text="北 井\n四七号",Position=new(0,1.56f,-.14f),Rotation=plaque.Rotation};
        AddChild(inscription);
        Part(new(0,2.23f,-.53f),new(1.22f,.09f,.36f),oak);
        Part(new(0,2.32f,-.53f),new(.86f,.10f,.25f),brass);
        for(int sign=-1;sign<=1;sign+=2) {
            Part(new(.39f*sign,.62f,.7f),new(.18f,.92f,.04f),"83232b");
            for(int i=0;i<3;i++) {
                float x=sign*(.72f-.12f*i), z=.06f+.23f*i, h=.52f-i*.11f;
                Part(new(x,.84f,z),new(.21f,.09f,0),brass,true);
                Part(new(x,.88f+h/2,z),new(.115f,h,0),"ffedb9",true);
                flames.Add(Part(new(x,.96f+h,z),new(.074f,.15f,0),"ffb243",true,true));
            }
        }
        // A miner's helmet with a warm inspection lamp.
        Part(new(0,.85f,.38f),new(.62f,.06f,0),brass,true);
        Part(new(0,.97f,.35f),new(.49f,.2f,0),"b56524",true);
        Part(new(0,1.09f,.35f),new(.36f,.07f,0),"e7a73a",true);
        Part(new(0,.99f,.6f),new(.17f,.17f,.08f),"fff4a8",false,true);
        glow=new OmniLight3D {LightColor=new Color("ffab56"),Position=new(0,1.45f,.8f),OmniRange=3.6f};
        AddChild(glow);
        token=Part(new(0,.46f,.716f),new(.42f,.29f,.07f),"ffcc70");
        // Body lies under the white shroud behind the tablet.
        Part(new(0,.44f,-1.7f),new(1.72f,.86f,1.15f),oak);
        Part(new(0,.94f,-1.7f),new(1.91f,.21f,1.22f),"d9d3bd");
        Part(new(.17f,1.15f,-1.7f),new(1.18f,.26f,.7f),"ece7d8");
        Part(new(-.59f,1.15f,-1.7f),new(.4f,.28f,.44f),"f9f1d5");
        MarkNamed(false);
    }
    public void MarkNamed(bool named) {
        token.Visible=named;
        inscription.Text=named ? "北 井\n埃利斯" : "北 井\n四七号";
    }
    public override void _Process(double delta) {
        age+=delta;
        glow.LightEnergy=1.45f+.09f*Mathf.Sin((float)age*6);
        for(int i=0;i<flames.Count;i++) flames[i].Scale=new(1,1+.2f*Mathf.Sin((float)age*9+i),1);
    }
}
