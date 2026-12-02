package engine.system.text
{
   import engine.MEngine;
   import engine.MTexture;
   import engine.system.MT;
   import flash.display.BitmapData;
   import flash.geom.Point;
   import flash.geom.Rectangle;
   import flash.utils.Dictionary;
   
   public class MFont
   {
      
      public static var defaultFont:MFont;
      
      public static var fonts:Array;
      
      private static var zeroPoint:Point = new Point();
      
      public var textureID:int;
      
      public var texture:MTexture;
      
      public var chars:Dictionary;
      
      public var height:Number;
      
      public function MFont()
      {
         super();
         chars = new Dictionary();
      }
      
      public static function fromXML(param1:XML) : void
      {
         var _loc8_:int = 0;
         var _loc10_:MFont = null;
         var _loc6_:MTexture = null;
         var _loc7_:XMLList = null;
         var _loc11_:int = 0;
         var _loc2_:CharData = null;
         var _loc3_:Rectangle = null;
         fonts = [];
         var _loc9_:XMLList = param1.elements("font");
         for each(var _loc5_:XML in _loc9_)
         {
            _loc8_ = parseInt(_loc5_.@id);
            _loc10_ = new MFont();
            _loc10_.textureID = parseInt(_loc5_.@texture);
            _loc10_.texture = MT.getAnim(_loc10_.textureID)[0];
            _loc6_ = _loc10_.texture;
            _loc7_ = _loc5_.elements("c");
            for each(var _loc4_:XML in _loc7_)
            {
               _loc11_ = parseInt(_loc4_.@id);
               _loc2_ = new CharData();
               _loc2_.l = parseFloat(_loc4_.@l);
               _loc2_.r = parseFloat(_loc4_.@r);
               _loc2_.t = parseFloat(_loc4_.@t);
               _loc2_.b = parseFloat(_loc4_.@b);
               if(!(true || MEngine.hardware))
               {
                  _loc3_ = new Rectangle(int(_loc2_.l * _loc6_.b.width),int(_loc2_.t * _loc6_.b.height),int((_loc2_.r - _loc2_.l) * _loc6_.b.width + 0.5),int((_loc2_.b - _loc2_.t) * _loc6_.b.height + 0.5));
                  if(_loc3_.width >= 1 && _loc3_.height >= 1)
                  {
                     _loc2_.bitmapData = new BitmapData(_loc3_.width,_loc3_.height,true,0);
                     _loc2_.bitmapData.copyPixels(_loc6_.b,_loc3_,zeroPoint);
                  }
               }
               _loc10_.chars[_loc11_] = _loc2_;
            }
            _loc10_.recalcHeight();
            fonts[_loc8_] = _loc10_;
         }
      }
      
      public function recalcHeight() : void
      {
         height = (chars[48].b - chars[48].t) * 4;
      }
   }
}

