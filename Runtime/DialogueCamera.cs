using Godot;
namespace ChimneyCity;

internal static class DialogueCamera
{
    // Orthographic camera. Shift along the ground only by the overflow beyond the visible stage.
    internal static void KeepVisible(Node game,Camera3D camera,DialogueFrame frame,Vector3 subject,double delta) {
        var screen=camera.GetViewport().GetVisibleRect().Size;
        var feet=camera.UnprojectPosition(subject);
        float scale=camera.Size/screen.Y;
        float top=24+1.75f/scale;
        float bottom=Mathf.Max(top,frame.GetGlobalRect().Position.Y-20);
        float side=22+.48f/scale;
        var inside=new Vector2(Mathf.Clamp(feet.X,side,screen.X-side),Mathf.Clamp(feet.Y,top,bottom));
        var overflow=feet-inside;
        if(overflow.LengthSquared()<.25f) return;
        var right=camera.GlobalBasis.X;
        var down=new Vector3(-right.Z,0,right.X);
        var shift=right*overflow.X+down*(overflow.Y/Mathf.Max(.1f,Mathf.Abs(camera.GlobalBasis.Z.Y)));
        game.Set("focus",game.Get("focus").AsVector3()+shift*scale*(1-Mathf.Exp(-12*(float)delta)));
    }
}
