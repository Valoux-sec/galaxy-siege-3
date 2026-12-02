package engine.reest
{
   import engine.system.StringBuilder;
   import engine.system.getNextPowerOfTwo;
   import flash.display.MovieClip;
   import flash.display.Sprite;
   import flash.geom.Rectangle;
   import flash.utils.getDefinitionByName;
   
   public class GreestRecord
   {
      
      private static var tp:Sprite = new Sprite();
      
      public var c:Class;
      
      public var id:uint;
      
      public var className:String;
      
      public var rect:Rectangle;
      
      public var midX:Number;
      
      public var midY:Number;
      
      public function GreestRecord()
      {
         super();
      }
      
      public function toXML(param1:StringBuilder) : void
      {
         if(!rect || isNaN(rect.x))
         {
            param1.append("<item cn=\"" + className + "\" id=\"" + id + "\"/>");
            return;
         }
         param1.append("<item cn=\"" + className + "\" id=\"" + id + "\" x=\"" + rect.x + "\" y=\"" + rect.y + "\" w=\"" + rect.width + "\" h=\"" + rect.height + "\" mx=\"" + midX + "\" my=\"" + midY + "\"/>");
      }
      
      public function init(param1:String, param2:uint) : void
      {
         this.id = param2;
         this.className = param1;
      }
      
      public function classInit() : void
      {
         try
         {
            c = getDefinitionByName(className.replace(":",".")) as Class;
         }
         catch(e:Error)
         {
         }
      }
      
      public function rectInit() : void
      {
         var _loc2_:MovieClip = null;
         var _loc1_:Rectangle = null;
         if(className && className != "NoImagePic")
         {
            try
            {
               c = getDefinitionByName(className.replace(":",".")) as Class;
            }
            catch(e:Error)
            {
               c = null;
            }
         }
         if(c)
         {
            if(!rect)
            {
               rect = new Rectangle();
               _loc2_ = new c();
               _loc1_ = _loc2_.getBounds(tp);
               _loc1_.width = getNextPowerOfTwo(_loc1_.width * 0.9);
               _loc1_.height = getNextPowerOfTwo(_loc1_.height * 0.9);
               if(_loc1_.x < _loc1_.width * -0.1)
               {
                  rect.x = _loc1_.width / -2;
               }
               if(_loc1_.y < _loc1_.height * -0.1)
               {
                  rect.y = _loc1_.height / -2;
               }
               rect.width = _loc1_.width;
               rect.height = _loc1_.height;
               midX = 0;
               midY = 0;
            }
         }
      }
   }
}

