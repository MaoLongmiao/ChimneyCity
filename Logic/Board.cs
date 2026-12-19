using System;
using System.Collections.Generic;
using System.Linq;

namespace ChimneyCity {
    // Tiles use x + 100*y. The playfield excludes the outer scenery strip.
    static partial class Rules {
        const int Row=100;
        static int width, height;
        static readonly int[] Directions={-1,1,Row,-Row};
        static HashSet<int> cover=new HashSet<int>();
        static int I(string[] a,int index){return int.Parse(a[index]);}
        static int[] ListOf(string text){
            if(text=="-") return new int[0];
            return Array.ConvertAll(text.Split(','),int.Parse);
        }
        static string Pack(IEnumerable<int> values){return string.Join(",",values);}
        static int X(int id){return id%Row;}
        static int Y(int id){return id/Row;}
        static double Distance(int p,int q){
            int dx=X(p)-X(q),dy=Y(p)-Y(q);
            return Math.Sqrt(dx*dx+dy*dy);
        }
        static bool Inside(int p){return X(p)>0 && X(p)<width && Y(p)>0 && Y(p)<height;}
        static string Configure(string[] args){
            width=I(args,1); height=I(args,2);
            if(width>=Row || width<3 || height<3) throw new ArgumentException("map bounds");
            cover=new HashSet<int>(ListOf(args[3]));
            return "ok";
        }
        static bool InSight(int p,int q,double range)=>Distance(p,q)<=range+.01 && Obstruction(p,q)==0;
        // The guide and the hit check must use the same samples and rounding.
        internal static int Obstruction(int p,int q){
            for(int n=1;n<32;n++){
                int x=(X(p)*(32-n)+X(q)*n+16)/32;
                int y=(Y(p)*(32-n)+Y(q)*n+16)/32;
                if(cover.Contains(x+Row*y)) return n;
            }
            return 0;
        }
        static Dictionary<int,int[]> Paths(int start,int steps,HashSet<int> occupied) {
            var queue=new Queue<int>();
            var result=new Dictionary<int,int[]>();
            queue.Enqueue(start); result[start]=new int[0];
            while(queue.Count>0){
                int from=queue.Dequeue();
                var previous=result[from];
                if(previous.Length>=steps) continue;
                foreach(int d in Directions){
                    int next=from+d;
                    if(!Inside(next)||cover.Contains(next)||occupied.Contains(next)||result.ContainsKey(next)) continue;
                    var path=new int[previous.Length+1];
                    previous.CopyTo(path,0); path[previous.Length]=next;
                    result.Add(next,path);
                    queue.Enqueue(next);
                }
            }
            return result;
        }
        static string Flood(string[] a){
            var area=Paths(I(a,1),I(a,2),new HashSet<int>(ListOf(a[3])));
            return string.Join(";",area.Select(k=>k.Key+","+Pack(k.Value)));
        }
        static string Deploy(string[] a){
            int origin=I(a,1);
            var blocked=new HashSet<int>(ListOf(a[2]));
            var party=ListOf(a[3]);
            var legal=Paths(origin,6,blocked);
            var placed=new List<int>();
            foreach(int current in party){
                int choice=-1; double lowest=double.PositiveInfinity;
                foreach(var kv in legal){
                    if(placed.Contains(kv.Key)||blocked.Contains(kv.Key)) continue;
                    double cost=kv.Value.Length+.25*Distance(current,kv.Key);
                    foreach(int other in placed){
                        double space=Distance(other,kv.Key);
                        if(space<1.95) cost+=16;
                    }
                    if(cost<lowest){choice=kv.Key;lowest=cost;}
                }
                if(choice<0) throw new Exception("no legal deployment");
                placed.Add(choice);
            }
            return Pack(placed);
        }
        static string Plan(string[] a){
            int start=I(a,1);
            bool melee=I(a,2)!=0;
            var allies=ListOf(a[3]);
            var hp=ListOf(a[4]);
            var blocked=new HashSet<int>(ListOf(a[5]));
            blocked.UnionWith(allies);
            var paths=Paths(start,melee?4:3,blocked);
            int dest=start,victim=-1; double best=double.PositiveInfinity;
            foreach(var step in paths){
                for(int i=0;i<allies.Length;i++){
                    if(hp[i]<=0) continue;
                    double d=Distance(step.Key,allies[i]);
                    double score=step.Value.Length*.2+d*.05+hp[i]*.01;
                    if(!InSight(step.Key,allies[i],melee?1.5:8)) score+=100+d;
                    if(score<best){best=score;dest=step.Key;victim=i;}
                }
            }
            return victim+","+dest+","+Pack(paths[dest]);
        }
        static string Watch(string[] a){
            var solid=new HashSet<int>(ListOf(a[2]));
            var marked=new HashSet<int>();
            foreach(var eye in ListOf(a[1])){
                for(int dx=0;dx<=6;dx++) for(int dy=-5;dy<=5;dy++){
                    int p=eye-dx+dy*Row;
                    if(!Inside(p)||Math.Abs(dy)>.85*dx+.35||Distance(eye,p)>6) continue;
                    bool ok=true;
                    for(int j=1;j<24;j++){
                        int tile=(X(eye)*24-dx*j+12)/24+Row*((Y(eye)*24+dy*j+12)/24);
                        if(tile!=eye && solid.Contains(tile)){ok=false;break;}
                    }
                    if(ok) marked.Add(p);
                }
            }
            return marked.Count==0?"-":Pack(marked);
        }
    }
}
