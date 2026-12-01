package gameObjects
{
   import flash.geom.Point;
   
   public class TakerMagnet extends Taker
   {
      
      private static var p:Point = new Point();
      
      public function TakerMagnet()
      {
         super();
      }
      
      override public function update() : void
      {
         var _loc4_:Number = NaN;
         var _loc6_:Number = NaN;
         var _loc5_:Number = NaN;
         var _loc1_:Array = Resource.all;
         var _loc2_:Number = module.range;
         _loc2_ *= _loc2_;
         for each(var _loc3_:Resource in _loc1_)
         {
            _loc4_ = x_Global - _loc3_.x_Global;
            _loc6_ = y_Global - _loc3_.y_Global;
            _loc5_ = _loc4_ * _loc4_ + _loc6_ * _loc6_;
            if(_loc5_ <= _loc2_)
            {
               p.x = _loc4_;
               p.y = _loc6_;
               p.normalize(2.5);
               _loc3_.x += p.x;
               _loc3_.y += p.y;
               if(_loc5_ < 13)
               {
                  _loc3_.dispose();
                  if(onTake(_loc3_))
                  {
                     return;
                  }
               }
            }
         }
      }
   }
}

