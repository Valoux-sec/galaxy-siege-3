package engine
{
   import flash.display.Bitmap;
   import flash.display.BitmapData;
   import flash.display.DisplayObject;
   import flash.display.MovieClip;
   import flash.display.Sprite;
   import flash.display3D.Context3D;
   import flash.display3D.textures.Texture;
   import flash.geom.Matrix;
   import flash.geom.Point;
   import flash.geom.Rectangle;
   
   public class TextureCreator
   {
      
      private static const X2TEXTURESIFNEED:Boolean = true;
      
      public static var HDsize:Number = 1.75;
      
      public static var textureSizing:int = 1;
      
      private static var tsw:Number;
      
      private static var tsh:Number;
      
      private static var tsx:Number;
      
      private static var tsy:Number;
      
      private static var pointsOnVectorPic:Array;
      
      public static var pointsSet:Vector.<Array>;
      
      private static var defP:Point = new Point(1,1);
      
      private static var tmp_do:DisplayObject = new Sprite();
      
      public function TextureCreator()
      {
         super();
      }
      
      public static function getNextPowerOfTwo(param1:int) : int
      {
         var _loc2_:int = 1;
         while(_loc2_ < param1)
         {
            _loc2_ *= 2;
         }
         return _loc2_;
      }
      
      public static function fromBitmap(param1:MTexture, param2:Bitmap, param3:Boolean = false, param4:Boolean = false) : MTexture
      {
         return fromBitmapData(param1,param2.bitmapData,param3,param4);
      }
      
      public static function fromBitmapData(param1:MTexture, param2:BitmapData, param3:Boolean = false, param4:Boolean = false) : MTexture
      {
         var _loc7_:int = 0;
         var _loc9_:int = 0;
         var _loc6_:BitmapData = null;
         var _loc8_:int = param2.width;
         var _loc5_:int = param2.height;
         if(true || MEngine.hardware)
         {
            _loc7_ = getNextPowerOfTwo(param2.width);
            _loc9_ = getNextPowerOfTwo(param2.height);
         }
         else
         {
            _loc7_ = param2.width;
            _loc9_ = param2.height;
         }
         if(_loc7_ > _loc8_ || _loc9_ > _loc5_)
         {
            _loc6_ = new BitmapData(_loc7_,_loc9_,true,0);
            _loc6_.copyPixels(param2,param2.rect,new Point());
            param2 = _loc6_;
         }
         if(!param1)
         {
            param1 = new MTexture();
         }
         else
         {
            disposeTexture(param1);
         }
         if(true || MEngine.hardware)
         {
            if(!Context.context)
            {
               throw new Error("context missing");
            }
            param1.init((Context.context as Context3D).createTexture(_loc7_,_loc9_,"bgra",param4),null,_loc7_ / textureSizing,_loc9_ / textureSizing);
            uploadBitmapData(param1,param2,param3);
         }
         else
         {
            param1.init(null,param2,_loc7_ / textureSizing,_loc9_ / textureSizing);
         }
         return param1;
      }
      
      public static function getTextureFromVectorPic(param1:MTexture, param2:*, param3:Rectangle = null, param4:Boolean = false) : MTexture
      {
         var _loc5_:MovieClip = null;
         var _loc9_:BitmapData = null;
         var _loc8_:int = 0;
         var _loc7_:DisplayObject = null;
         pointsOnVectorPic = null;
         if(!param2)
         {
            return null;
         }
         if(param3)
         {
            param3 = param3.clone();
         }
         if(param2 is Class)
         {
            _loc5_ = new param2();
         }
         else
         {
            _loc5_ = param2 as MovieClip;
         }
         tsw = _loc5_.scaleX;
         tsh = _loc5_.scaleY;
         tsx = _loc5_.x;
         tsy = _loc5_.y;
         if(Math.max(MEngine.sizeMultiplierX,MEngine.sizeMultiplierY) >= HDsize && MEngine.hardware)
         {
            textureSizing = 2;
            _loc5_.scaleX *= 2;
            _loc5_.scaleY *= 2;
            if(param3)
            {
               param3.left *= 2;
               param3.right *= 2;
               param3.top *= 2;
               param3.bottom *= 2;
            }
         }
         if(!param3)
         {
            _loc9_ = new BitmapData(getNextPowerOfTwo(_loc5_.width),getNextPowerOfTwo(_loc5_.height),true,0);
            param3 = new Rectangle(0,0,_loc9_.width,_loc9_.height);
            if(_loc5_.getRect(tmp_do).x < -1.5)
            {
               param3.offset(param3.width / -2,param3.height / -2);
            }
         }
         else
         {
            _loc9_ = new BitmapData(param3.width,param3.height,true,0);
         }
         _loc8_ = 0;
         while(_loc8_ < _loc5_.numChildren)
         {
            _loc7_ = _loc5_.getChildAt(_loc8_);
            if(_loc7_.name.indexOf("point_") === 0)
            {
               if(!pointsOnVectorPic)
               {
                  pointsOnVectorPic = [];
               }
               pointsOnVectorPic[_loc7_.name.replace("point_","")] = new Point(_loc7_.x - (param3.x + param3.width / 2) / textureSizing,_loc7_.y - (param3.y + param3.height / 2) / textureSizing);
               _loc7_.parent.removeChild(_loc7_);
            }
            _loc8_++;
         }
         var _loc6_:Bitmap = new Bitmap(_loc9_);
         if(param3)
         {
            _loc5_.x = -param3.left;
            _loc5_.y = -param3.top;
         }
         _loc9_.draw(_loc5_,_loc5_.transform.matrix);
         _loc5_.scaleX = tsw;
         _loc5_.scaleY = tsh;
         _loc5_.x = tsx;
         _loc5_.y = tsy;
         param1 = fromBitmap(param1,_loc6_,param4,false);
         if(MEngine.hardware)
         {
            _loc9_.dispose();
         }
         return param1;
      }
      
      public static function getTextureSetFromVectorMovie(param1:Vector.<MTexture>, param2:*, param3:Rectangle = null, param4:Boolean = false) : Vector.<MTexture>
      {
         var _loc5_:MovieClip = null;
         var _loc8_:int = 0;
         var _loc6_:* = undefined;
         pointsSet = null;
         if(!param2)
         {
            return null;
         }
         if(param2 is Class)
         {
            _loc5_ = new param2();
         }
         else
         {
            _loc5_ = param2;
         }
         var _loc7_:int = 0;
         if(!param1)
         {
            param1 = new Vector.<MTexture>(_loc5_.totalFrames,false);
         }
         if(!param3)
         {
            param3 = new Rectangle(0,0,getNextPowerOfTwo(_loc5_.width),getNextPowerOfTwo(_loc5_.height));
            if(_loc5_.getRect(tmp_do).x < -1.5)
            {
               param3.offset(param3.width / -2,param3.height / -2);
            }
         }
         _loc8_ = 0;
         while(_loc8_ < _loc5_.totalFrames)
         {
            if(!_loc5_.getChildByName("loopFrameMarker"))
            {
               param1[_loc7_] = getTextureFromVectorPic(param1[_loc7_],_loc5_,param3.clone(),param4);
               if(pointsOnVectorPic)
               {
                  if(!pointsSet)
                  {
                     pointsSet = new Vector.<Array>(_loc5_.totalFrames,true);
                  }
                  pointsSet[_loc7_] = pointsOnVectorPic;
               }
               _loc7_++;
            }
            _loc5_.nextFrame();
            _loc8_++;
         }
         if(_loc7_ != param1.length)
         {
            _loc6_ = param1;
            param1 = new Vector.<MTexture>(_loc7_,false);
            _loc8_ = 0;
            while(_loc8_ < _loc7_)
            {
               param1[_loc8_] = _loc6_[_loc8_];
               _loc8_++;
            }
         }
         if(param2 is MovieClip)
         {
            (param2 as MovieClip).stop();
         }
         return param1;
      }
      
      internal static function uploadBitmapData(param1:MTexture, param2:BitmapData, param3:Boolean) : void
      {
         var _loc6_:int = 0;
         var _loc9_:int = 0;
         var _loc7_:int = 0;
         var _loc4_:BitmapData = null;
         var _loc5_:Matrix = null;
         var _loc8_:Rectangle = null;
         param1.uploadFromBitmapData(param2);
         if(param3 && param2.width > 1 && param2.height > 1)
         {
            _loc6_ = param2.width >> 1;
            _loc9_ = param2.height >> 1;
            _loc7_ = 1;
            _loc4_ = new BitmapData(_loc6_,_loc9_,true,0);
            _loc5_ = new Matrix(0.5,0,0,0.5);
            _loc8_ = new Rectangle();
            while(_loc6_ >= 1 || _loc9_ >= 1)
            {
               _loc8_.width = _loc6_;
               _loc8_.height = _loc9_;
               _loc4_.fillRect(_loc8_,0);
               _loc4_.draw(param2,_loc5_,null,null,null,true);
               param1.uploadFromBitmapData(_loc4_,_loc7_++);
               _loc5_.scale(0.5,0.5);
               _loc6_ >>= 1;
               _loc9_ >>= 1;
            }
            _loc4_.dispose();
         }
      }
      
      public static function disposeTexture(param1:*) : void
      {
         var _loc2_:int = 0;
         if(param1)
         {
            if(param1 is Vector.<MTexture>)
            {
               _loc2_ = 0;
               while(_loc2_ < param1.length)
               {
                  try
                  {
                     (param1[_loc2_].t as Texture).dispose();
                  }
                  catch(e:Error)
                  {
                  }
                  param1[_loc2_].t = null;
                  _loc2_++;
               }
            }
            else if(param1 is MTexture)
            {
               if(param1.t)
               {
                  try
                  {
                     (param1.t as Texture).dispose();
                  }
                  catch(e:Error)
                  {
                  }
                  param1.t = null;
               }
            }
         }
      }
   }
}

