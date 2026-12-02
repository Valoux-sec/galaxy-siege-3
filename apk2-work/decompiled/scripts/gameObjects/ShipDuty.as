package gameObjects
{
   import gameObjects.scenes.GameplayScene;
   
   public class ShipDuty extends Ship
   {
      
      private var toX:Number;
      
      private var toY:Number;
      
      public var keepX:Number;
      
      public var module:Module;
      
      private var removeDaley:int;
      
      private var time:int;
      
      public function ShipDuty()
      {
         super();
      }
      
      override public function constructor() : void
      {
         super.constructor();
         removeDaley = 10;
         if(GameplayScene.ship)
         {
            newPointAtShip();
         }
         time = 1500;
      }
      
      private function newPointAtShip() : void
      {
         toY = 240;
         if(keepX > 0)
         {
            toX = GameplayScene.ship.x + keepX;
         }
         else
         {
            toX = GameplayScene.ship.x + keepX;
         }
      }
      
      private function deactivate() : void
      {
         var _loc1_:int = GameplayScene.allFriends.indexOf(module);
         if(_loc1_ >= 0)
         {
            GameplayScene.allFriends.slice(_loc1_,1);
         }
      }
      
      override public function update() : void
      {
         if(module.currentHP <= 0)
         {
            removeDaley = removeDaley - 1;
            if(removeDaley <= 0)
            {
               deactivate();
               remove();
               return;
            }
         }
         newPointAtShip();
         time = time - 1;
         if(time < 0 || Unit.teleportationTime || GameplayScene.winned)
         {
            deactivate();
            ySpeed -= 0.2;
            xSpeed += keepX / 100;
            if(y < -200)
            {
               module.currentHP = 0;
            }
         }
         else
         {
            ySpeed = (toY - y) / 70;
            xSpeed = (toX - x) / 90;
            xSpeed *= 0.85;
            ySpeed *= 0.85;
         }
         r = xSpeed * 0.1;
      }
   }
}

