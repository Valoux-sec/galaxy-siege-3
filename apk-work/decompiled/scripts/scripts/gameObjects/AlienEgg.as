package gameObjects
{
   import gameObjects.scenes.GameplayScene;
   
   public class AlienEgg extends StaticUnit
   {
      
      private var tryas:Number;
      
      public function AlienEgg()
      {
         super();
      }
      
      override public function updateLogic() : void
      {
         var _loc1_:Number = NaN;
         if(AlienHeart.started == 2)
         {
            super.updateLogic();
            if(currentDelay <= 0)
            {
               currentDelay = delay + Math.random() * 15;
               var _loc2_:GameplayScene = GameplayScene;
               if(!gameObjects.scenes.GameplayScene._gameIsEnded && baseShoot())
               {
                  tryas = 19;
                  frame = 1;
                  animSpeed = 0.02;
               }
            }
            if(frame == 0)
            {
               animSpeed = 0;
            }
            if(tryas > 0)
            {
               tryas -= 0.3;
               _loc1_ = Math.sin(tryas) * tryas * 0.01;
               scaleX = 1 + _loc1_;
               scaleY = 1 - _loc1_;
            }
            else
            {
               scaleX = 1;
               scaleY = 1;
            }
         }
      }
      
      public function baseShoot() : Boolean
      {
         var _loc1_:Alien = null;
         var _loc3_:Number = NaN;
         var _loc2_:Number = NaN;
         if(Unit.enemies.length < 120)
         {
            _loc1_ = GameplayScene.spawnAlien("alien_L",Alien.settingsSmall,x_Global,y_Global);
            _loc1_.r = r_Global;
            _loc3_ = Math.cos(r_Global);
            _loc2_ = Math.sin(r_Global);
            _loc1_.x += _loc3_ * 34;
            _loc1_.y += _loc2_ * 34;
            _loc1_.xSpeed = _loc3_ * 2 + Random.rnd() - 0.5;
            _loc1_.ySpeed = _loc2_ * 2 + Random.rnd() - 0.5;
            return true;
         }
         return false;
      }
   }
}

