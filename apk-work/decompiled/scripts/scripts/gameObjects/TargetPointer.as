package gameObjects
{
   import engine.MDisplayObject;
   import engine.MDisplayObjectContainer;
   import engine.MSprite;
   import engine.MTextField;
   
   public class TargetPointer extends MDisplayObjectContainer
   {
      
      private static var CDELAY:int;
      
      public var dist:MTextField;
      
      public var arrow:MSprite;
      
      public var target:MDisplayObject;
      
      private var showedDist:int;
      
      private var delay:int;
      
      public function TargetPointer()
      {
         super();
      }
      
      public static function resetDelay() : void
      {
         CDELAY = 60;
      }
      
      public function init(param1:MDisplayObject) : void
      {
         delay = CDELAY;
         target = param1;
         showedDist = -1;
         CDELAY += 20 + Math.random() * 20;
      }
      
      override public function update() : void
      {
         var _loc1_:Number = NaN;
         var _loc2_:Number = NaN;
         var _loc3_:int = 0;
         visible = false;
         if(delay > 16)
         {
            delay = delay - 1;
            return;
         }
         if(target.y_Global < 0)
         {
            visible = true;
            y = 0;
            if(target.y_Global > 480)
            {
               visible = true;
               y = 480;
            }
            else
            {
               y = target.y_Global;
            }
            if(target.x_Global < 0)
            {
               visible = true;
               x = 0;
            }
            else if(target.x_Global > 750)
            {
               visible = true;
               x = 750;
            }
            else
            {
               x = target.x_Global;
            }
            if(visible)
            {
               if(delay > 0)
               {
                  delay = delay - 1;
                  visible = (delay & 2) == 0;
               }
               if(x < 40)
               {
                  x = 40;
               }
               else if(x > 710)
               {
                  x = 710;
               }
               if(y < 40)
               {
                  y = 40;
               }
               else if(y > 440)
               {
                  y = 440;
               }
               _loc1_ = target.x_Global - 375;
               _loc2_ = target.y_Global - 240;
               arrow.r = Math.atan2(target.y_Global - y,target.x_Global - x);
               _loc3_ = Math.sqrt(_loc1_ * _loc1_ + _loc2_ * _loc2_) / 50;
               if(_loc3_ != showedDist)
               {
                  dist.setText(_loc3_.toString() + "m");
                  showedDist = _loc3_;
               }
            }
            else
            {
               delay = 20;
            }
            return;
         }
         remove();
      }
   }
}

