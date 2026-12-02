package engine.system
{
   import engine.MTexture;
   import engine.TextureCreator;
   import engine.reest.GreestRecord;
   import engine.reest.Reests;
   import flash.display.BitmapData;
   
   public class MT
   {
      
      private static var textures:Vector.<Vector.<MTexture>>;
      
      public static var midX:Vector.<Number>;
      
      public static var midY:Vector.<Number>;
      
      public static var points:Vector.<Vector.<Array>>;
      
      private static var supplantedSuites:Vector.<String>;
      
      private static var loadedForPrefix:Array;
      
      private static var loadedForPrefixIds:Object;
      
      public static var prefixes:Array;
      
      public function MT()
      {
         super();
      }
      
      public static function initAll() : void
      {
         var _loc1_:Vector.<Vector.<MTexture>> = undefined;
         var _loc2_:int = 0;
         dismissAll();
         if(textures)
         {
            _loc1_ = textures;
         }
         textures = new Vector.<Vector.<MTexture>>(Reests.greest.items.length,true);
         points = new Vector.<Vector.<Array>>(Reests.greest.items.length,true);
         midX = new Vector.<Number>(Reests.greest.items.length,true);
         midY = new Vector.<Number>(Reests.greest.items.length,true);
         supplantedSuites = new Vector.<String>(Reests.greest.items.length,true);
         loadedForPrefix = [];
         if(!loadedForPrefixIds)
         {
            loadedForPrefixIds = {};
         }
         if(_loc1_)
         {
            _loc2_ = 0;
            while(_loc2_ < _loc1_.length)
            {
               textures[_loc2_] = _loc1_[_loc2_];
               _loc2_++;
            }
            _loc1_ = null;
         }
         _loc2_ = 0;
         while(_loc2_ < Reests.greest.items.length)
         {
            recreateTexture(_loc2_);
            _loc2_++;
         }
         for each(_loc2_ in loadedForPrefixIds)
         {
            recreateTexture(_loc2_,true);
         }
      }
      
      public static function overwriteTexture(param1:int, param2:BitmapData, param3:int = 0) : void
      {
         if(param3 === textures[param1].length)
         {
            trace("Expand textures set");
            textures[param1][param3] = null;
         }
         textures[param1][param3] = TextureCreator.fromBitmapData(textures[param1][param3],param2);
      }
      
      public static function recreateTexture(param1:int, param2:Boolean = false) : void
      {
         var _loc4_:GreestRecord = Reests.greest.items[param1];
         if(_loc4_)
         {
            if(prefixes)
            {
               if(!supplantedSuites[param1])
               {
                  for each(var _loc3_:String in prefixes)
                  {
                     if(_loc4_.className.indexOf(_loc3_) === 0)
                     {
                        supplantedSuites[param1] = _loc3_;
                        break;
                     }
                  }
               }
            }
            if(!prefixes || param2 || !supplantedSuites[param1])
            {
               textures[param1] = TextureCreator.getTextureSetFromVectorMovie(textures[_loc4_.id],_loc4_.c,_loc4_.rect,_loc4_.className.indexOf("Font_clip") == 0);
               if(TextureCreator.pointsSet)
               {
                  points[param1] = TextureCreator.pointsSet;
               }
               if(prefixes)
               {
                  if(supplantedSuites[param1])
                  {
                     _loc3_ = supplantedSuites[param1];
                     loadedForPrefix[_loc3_] = textures[param1];
                     loadedForPrefixIds[_loc3_] = param1;
                  }
               }
            }
            if(_loc4_.midX === 0 && _loc4_.midY === 0)
            {
               midX[param1] = NaN;
            }
            else
            {
               midX[param1] = _loc4_.midX;
               midY[param1] = _loc4_.midY;
            }
         }
      }
      
      public static function setmXYTexture(param1:int, param2:Number, param3:Number) : void
      {
         var _loc4_:GreestRecord = Reests.greest.items[param1];
         if(_loc4_)
         {
            if(param2 === 0 && param3 === 0)
            {
               midX[_loc4_.id] = NaN;
            }
            else
            {
               midX[_loc4_.id] = param2;
               midY[_loc4_.id] = param3;
            }
         }
      }
      
      public static function getAnim(param1:int) : Vector.<MTexture>
      {
         var _loc2_:String = null;
         var _loc3_:Vector.<MTexture> = undefined;
         if(param1 >= textures.length)
         {
            param1 = 0;
         }
         if(supplantedSuites[param1])
         {
            _loc2_ = supplantedSuites[param1];
            _loc3_ = loadedForPrefix[_loc2_];
            if(!_loc3_ || _loc3_ != textures[param1])
            {
               TextureCreator.disposeTexture(_loc3_);
               recreateTexture(param1,true);
            }
         }
         return textures[param1];
      }
      
      internal static function dismissAll() : void
      {
         for each(var _loc1_:Vector.<MTexture> in textures)
         {
            TextureCreator.disposeTexture(_loc1_);
         }
      }
   }
}

