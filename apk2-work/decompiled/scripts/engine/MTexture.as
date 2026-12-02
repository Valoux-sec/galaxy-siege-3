package engine
{
   import flash.display.BitmapData;
   import flash.display3D.textures.Texture;
   import flash.geom.Matrix;
   
   public class MTexture
   {
      
      public var t:*;
      
      public var b:BitmapData;
      
      public var a:Array;
      
      public var textureW:Number;
      
      public var textureH:Number;
      
      public function MTexture()
      {
         super();
      }
      
      public function init(param1:*, param2:BitmapData, param3:Number, param4:Number) : void
      {
         textureW = param3 / 2;
         textureH = param4 / 2;
         t = param1;
         b = param2;
      }
      
      public function uploadFromBitmapData(param1:BitmapData, param2:uint = 0) : void
      {
         (t as Texture).uploadFromBitmapData(param1,param2);
      }
      
      public function getSlice9Data() : Array
      {
         var _loc2_:Matrix = null;
         var _loc1_:BitmapData = null;
         if(!a)
         {
            a = [];
            _loc2_ = new Matrix();
            _loc1_ = new BitmapData(b.width / 4,b.height / 4,true,0);
            _loc1_.draw(b);
            a.push(_loc1_);
            _loc1_ = new BitmapData(b.width / 4,b.height / 4,true,0);
            _loc2_.tx = b.width * -0.75;
            _loc1_.draw(b,_loc2_);
            a.push(_loc1_);
            _loc1_ = new BitmapData(b.width / 4,b.height / 4,true,0);
            _loc2_.ty = b.height * -0.75;
            _loc1_.draw(b,_loc2_);
            a.push(_loc1_);
            _loc1_ = new BitmapData(b.width / 4,b.height / 4,true,0);
            _loc2_.tx = 0;
            _loc1_.draw(b,_loc2_);
            a.push(_loc1_);
            _loc1_ = new BitmapData(b.width / 2,b.height / 4,true,0);
            _loc2_.ty = 0;
            _loc2_.tx = b.width / -4;
            _loc1_.draw(b,_loc2_);
            a.push(_loc1_);
            _loc1_ = new BitmapData(b.width / 2,b.height / 4,true,0);
            _loc2_.ty = b.height * -0.75;
            _loc1_.draw(b,_loc2_);
            a.push(_loc1_);
            _loc1_ = new BitmapData(b.width / 4,b.height / 2,true,0);
            _loc2_.ty = b.height / -4;
            _loc2_.tx = 0;
            _loc1_.draw(b,_loc2_);
            a.push(_loc1_);
            _loc1_ = new BitmapData(b.width / 4,b.height / 2,true,0);
            _loc2_.tx = b.width * -0.75;
            _loc1_.draw(b,_loc2_);
            a.push(_loc1_);
            _loc1_ = new BitmapData(b.width / 2,b.height / 2,true,0);
            _loc2_.tx = b.width / -4;
            _loc2_.ty = b.height / -4;
            _loc1_.draw(b,_loc2_);
            a.push(_loc1_);
         }
         return a;
      }
   }
}

