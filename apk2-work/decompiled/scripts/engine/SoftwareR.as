package engine
{
   import flash.display.Bitmap;
   import flash.display.BitmapData;
   import flash.display.Sprite;
   import flash.filters.ColorMatrixFilter;
   import flash.filters.GlowFilter;
   import flash.geom.ColorTransform;
   import flash.geom.Matrix;
   import flash.geom.Point;
   
   public class SoftwareR
   {
      
      private static var canvas:BitmapData;
      
      public static var bitmap:Bitmap;
      
      private static var renderer:Bitmap;
      
      private static var w2:Number;
      
      private static var h2:Number;
      
      private static var sin:Number;
      
      private static var cos:Number;
      
      private static var currentTintR:Number = 0;
      
      private static var currentTintG:Number = 0;
      
      private static var currentTintB:Number = 0;
      
      private static var lw:Number;
      
      private static var lh:Number;
      
      private static var s:Sprite = new Sprite();
      
      private static var m:Matrix = new Matrix();
      
      private static var m2:Matrix = new Matrix();
      
      private static var ctf:ColorTransform = new ColorTransform();
      
      private static var ct:ColorTransform = new ColorTransform();
      
      private static var letterMatrix:Matrix = new Matrix();
      
      private static var colorM:Array = new Array(0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0);
      
      private static var cm:ColorMatrixFilter = new ColorMatrixFilter(colorM);
      
      private static var lf:Array = new Array(cm);
      
      private static var highlighted:Array = new Array(new GlowFilter(4294967040,1,5,5,20));
      
      private static var tp:Point = new Point();
      
      public function SoftwareR()
      {
         super();
      }
      
      public static function init() : void
      {
         canvas = new BitmapData(820,480,false,0);
         bitmap = new Bitmap(canvas);
         bitmap.x = 0;
         bitmap.y = 0;
         MEngine.instance.addChild(bitmap);
         renderer = new Bitmap();
      }
      
      public static function clear(param1:uint) : void
      {
         canvas.fillRect(canvas.rect,param1);
      }
      
      public static function renderFill(param1:BitmapData, param2:Number, param3:Number, param4:Number, param5:Number, param6:Number, param7:Number, param8:Number, param9:Number, param10:Number, param11:Number, param12:Number) : void
      {
         w2 = param2 + param2;
         h2 = param3 + param3;
         m.a = w2 / param1.width / param9;
         m.d = h2 / param1.height / param10;
         m.tx = -param2 - param11 * param1.width;
         m.ty = -param3 - param12 * param1.height;
         s.graphics.clear();
         s.graphics.beginBitmapFill(param1,m);
         s.graphics.drawRect(-param2,-param3,w2,h2);
         s.graphics.endFill();
         m2.tx = param4;
         m2.ty = param5;
         m2.a = param6;
         m2.b = param7;
         m2.c = -param7;
         m2.d = param6;
         ctf.alphaMultiplier = param8;
         canvas.draw(s,m2,ctf);
      }
      
      public static function present() : void
      {
      }
      
      public static function renderRect(param1:MTexture, param2:Number, param3:Number, param4:Number, param5:Number, param6:Number, param7:Number) : void
      {
         renderer.scaleX = param5 / param1.textureW;
         renderer.scaleY = param6 / param1.textureH;
         sin = Math.sin(param4);
         cos = Math.cos(param4);
         param5 = -param5;
         param6 = -param6;
         renderer.bitmapData = param1.b;
         renderer.x = param2 + cos * param5 - sin * param6;
         renderer.y = param3 + cos * param6 + sin * param5;
         ct.alphaMultiplier = param7;
         renderer.rotation = param4 * 57.2957795;
         canvas.draw(renderer,renderer.transform.matrix,ct,null,null,true);
      }
      
      public static function renderSlice9(param1:MTexture, param2:Number, param3:Number, param4:Number, param5:Number, param6:Number, param7:Number) : void
      {
         renderer.scaleX = 1;
         renderer.scaleY = 1;
         var _loc10_:Number = Math.min(0,-(param6 - param1.b.height / 4));
         var _loc12_:Number = Math.min(0,-(param5 - param1.b.width / 4));
         sin = Math.sin(param4);
         cos = Math.cos(param4);
         param5 = param1.b.width / -4;
         param6 = param1.b.height / -4;
         var _loc8_:Number = _loc12_ + param5;
         var _loc11_:Number = _loc10_ + param6;
         var _loc9_:Array = param1.getSlice9Data();
         ct.alphaMultiplier = param7;
         renderer.rotation = param4 * 57.2957795;
         renderer.bitmapData = _loc9_[0];
         renderer.x = param2 + cos * _loc8_ - sin * _loc11_;
         renderer.y = param3 + cos * _loc11_ + sin * _loc8_;
         canvas.draw(renderer,renderer.transform.matrix,ct,null,null,true);
         renderer.bitmapData = _loc9_[1];
         renderer.x = param2 - cos * _loc12_ - sin * _loc11_;
         renderer.y = param3 + cos * _loc11_ - sin * _loc12_;
         canvas.draw(renderer,renderer.transform.matrix,ct,null,null,true);
         renderer.bitmapData = _loc9_[2];
         renderer.x = param2 - cos * _loc12_ + sin * _loc10_;
         renderer.y = param3 - cos * _loc10_ - sin * _loc12_;
         canvas.draw(renderer,renderer.transform.matrix,ct,null,null,true);
         renderer.bitmapData = _loc9_[3];
         renderer.x = param2 + cos * _loc8_ + sin * _loc10_;
         renderer.y = param3 - cos * _loc10_ + sin * _loc8_;
         canvas.draw(renderer,renderer.transform.matrix,ct,null,null,true);
         if(_loc12_ < -0.01)
         {
            renderer.scaleX = _loc12_ / param1.b.width * -4;
            renderer.bitmapData = _loc9_[4];
            renderer.x = param2 + cos * _loc12_ - sin * _loc11_;
            renderer.y = param3 + cos * _loc11_ + sin * _loc12_;
            canvas.draw(renderer,renderer.transform.matrix,ct,null,null,true);
            renderer.bitmapData = _loc9_[5];
            renderer.x = param2 + cos * _loc12_ + sin * _loc10_;
            renderer.y = param3 - cos * _loc10_ + sin * _loc12_;
            canvas.draw(renderer,renderer.transform.matrix,ct,null,null,true);
         }
         if(_loc10_ < -0.01)
         {
            renderer.scaleX = 1;
            renderer.scaleY = _loc10_ / param1.b.height * -4;
            renderer.bitmapData = _loc9_[6];
            renderer.x = param2 + cos * _loc8_ - sin * _loc10_;
            renderer.y = param3 + cos * _loc10_ + sin * _loc8_;
            canvas.draw(renderer,renderer.transform.matrix,ct,null,null,true);
            renderer.bitmapData = _loc9_[7];
            renderer.x = param2 - cos * _loc12_ - sin * _loc10_;
            renderer.y = param3 + cos * _loc10_ - sin * _loc12_;
            canvas.draw(renderer,renderer.transform.matrix,ct,null,null,true);
            if(_loc12_ < -0.01)
            {
               renderer.scaleX = _loc12_ / param1.b.width * -4;
               renderer.bitmapData = _loc9_[8];
               renderer.x = param2 + cos * _loc12_ - sin * _loc10_;
               renderer.y = param3 + cos * _loc10_ + sin * _loc12_;
               canvas.draw(renderer,renderer.transform.matrix,ct,null,null,true);
            }
         }
      }
      
      public static function setTint(param1:Number, param2:Number, param3:Number) : void
      {
         if(currentTintR != param1 || currentTintG != param2 || currentTintB != param3)
         {
            currentTintR = param1;
            currentTintG = param2;
            currentTintB = param3;
            ct.redOffset = param1 * 255;
            ct.greenOffset = param2 * 255;
            ct.blueOffset = param3 * 255;
         }
      }
      
      public static function setLetterColorAndSize(param1:Number, param2:Number, param3:Number, param4:Number, param5:Number, param6:Number, param7:Number, param8:Number, param9:Number, param10:Number) : void
      {
         colorM[0] = param1;
         colorM[5] = param2;
         colorM[10] = param3;
         colorM[15] = param4;
         colorM[1] = param5;
         colorM[6] = param6;
         colorM[11] = param7;
         colorM[16] = param8;
         cm.matrix = colorM;
         lw = param9;
         lh = param10;
      }
      
      public static function renderSprite(param1:Sprite) : void
      {
         canvas.draw(param1,param1.transform.matrix);
      }
      
      public static function renderText(param1:Sprite, param2:Number, param3:Number, param4:Number, param5:Number) : void
      {
         letterMatrix.tx = param1.x + param2;
         letterMatrix.ty = param1.y + param3;
         letterMatrix.a = param4;
         letterMatrix.b = param5;
         letterMatrix.c = -param5;
         letterMatrix.d = param4;
         param1.filters = lf;
         canvas.draw(param1,letterMatrix,null,null,null,true);
      }
      
      public static function higlightBodeOn() : void
      {
         renderer.filters = highlighted;
      }
      
      public static function higlightBodeOff() : void
      {
         renderer.filters = null;
      }
      
      public static function copyPixels(param1:MTexture, param2:Number, param3:Number) : void
      {
         tp.x = param2;
         tp.y = param3;
         canvas.copyPixels(param1.b,param1.b.rect,tp);
      }
   }
}

