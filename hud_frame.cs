// UV regions of the supplied 1214-pixel HUD reference. Retain the original
// ornamental frame. Runtime text, fill, glints and HP are drawn independently.
using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.IO;
public static class HealthTrim {
    static Point[] Points(string text) {
        return Array.ConvertAll(text.Split(' '), p=>{
            string[] v=p.Split(',');
            return new Point(int.Parse(v[0]),int.Parse(v[1]));
        });
    }
    public static void Read(string path) {
        using(var img=new Bitmap(path))
        using(var outline=new GraphicsPath()) {
            if(img.Width!=1214)throw new InvalidDataException("Expected the supplied HUD reference");
            outline.AddPolygon(Points(
                "23,87 46,65 56,51 93,38 92,29 123,39 133,49 135,44 165,52 172,58 183,54 181,32 210,46 252,52 299,61 333,49 344,50 365,24 366,47 414,55 460,55 495,47 499,35 523,46 558,52 582,63 627,55 655,49 676,44 706,21 702,42 743,54 782,57 819,51 831,31 841,52 903,60 962,61 983,40 990,60 1016,67 1054,57 1099,61 1062,77 1055,83 1072,84 1091,98 1058,114 1071,126 1101,135 1050,139 972,138 948,144 904,140 912,147 851,138 753,144 757,156 710,144 614,143 586,147 550,140 429,145 435,151 379,139 275,139 282,146 239,139 171,134 162,142 130,150 119,155 93,163 96,155 52,143 48,130 24,106 45,112 45,82"));
            outline.AddPolygon(Points("174,81 231,79 250,83 265,79 466,79 481,81 499,79 692,79 716,82 732,79 932,79 950,82 960,79 1010,80 1031,97 1011,114 960,116 936,118 833,118 811,115 789,118 683,118 658,115 633,118 505,118 485,115 464,118 356,118 341,115 315,118 211,118 192,115 174,116"));
            using(var frame=new MemoryStream())
            using(var fill=new MemoryStream()){
                for(int y=20;y<164;y++)
                    for(int x=22;x<1102;x++){
                        var c=img.GetPixel(x,y);
                        bool inside=outline.IsVisible(x,y);
                        frame.WriteByte(c.R);frame.WriteByte(c.G);frame.WriteByte(c.B);
                        frame.WriteByte((byte)(inside?255:0));
                        if(y>=81 && y<115 && x>=177 && x<337) {
                            // Use luminance as a control for the animated color ramp.
                            byte v=(byte)Math.Min(255,(c.R*4+c.G*3+c.B*2)/7);
                            fill.WriteByte(v);fill.WriteByte(v);fill.WriteByte(v);fill.WriteByte(255);
                        }
                    }
                Console.WriteLine(Convert.ToBase64String(frame.ToArray()));
                Console.WriteLine(Convert.ToBase64String(fill.ToArray()));
            }
        }
    }
}
