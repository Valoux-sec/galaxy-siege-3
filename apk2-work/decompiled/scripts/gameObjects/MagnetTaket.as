package gameObjects
{
   import flash.geom.Point;
   import gameObjects.scenes.GameplayScene;
   
   public class MagnetTaket extends Taker
   {
      
      private static var p:Point = new Point();
      
      public function MagnetTaket()
      {
         super();
      }
      
      override public function landing() : void
      {
         super.landing();
         animation = 263;
      }
      
      override public function updateLogic() : void
      {
         var _loc2_:int = 0;
         var _loc1_:Array = GameplayScene.resources.childrens;
         for each(var _loc3_:Resource in _loc1_)
         {
            if(!_loc3_.underAttack)
            {
               _loc2_ = x_Global - _loc3_.x_Global;
               _loc2_ *= _loc2_;
               _loc2_ += (y_Global - _loc3_.y_Global) * (y_Global - _loc3_.y_Global);
               if(_loc2_ <= quadRange)
               {
                  if(_loc2_ < 80)
                  {
                     resTake(_loc3_);
                  }
                  else
                  {
                     p.x = x_Global - _loc3_.x_Global;
                     p.y = y_Global - _loc3_.y_Global;
                     p.normalize(2);
                     _loc3_.xSpeed = p.x;
                     _loc3_.ySpeed = p.y;
                  }
               }
            }
         }
      }
   }
}

