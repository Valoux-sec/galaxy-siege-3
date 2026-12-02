package gameObjects
{
   public class PowerUp extends Module
   {
      
      public function PowerUp()
      {
         super();
      }
      
      override public function landing() : void
      {
         var _loc1_:Gun = null;
         if(ship)
         {
            for each(var _loc2_:Module in ship.allModules)
            {
               _loc1_ = _loc2_ as Gun;
               if(_loc1_)
               {
                  _loc1_.fireDelay = _loc1_.fireDelay * 3 / 4;
               }
            }
         }
         super.landing();
      }
      
      override public function onDie() : void
      {
         var _loc1_:Gun = null;
         for each(var _loc2_:Module in ship.allModules)
         {
            _loc1_ = _loc2_ as Gun;
            if(_loc1_)
            {
               _loc1_.fireDelay = _loc1_.fireDelay * 4 / 3;
            }
         }
         super.onDie();
      }
   }
}

