package gameObjects
{
   import engine.Lib;
   import engine.sound.Sounder;
   import gameObjects.scenes.GameplayScene;
   
   public class RocketLauncher extends Gun
   {
      
      public var rocketType:String;
      
      private var rockPhase:Number = 5;
      
      public function RocketLauncher()
      {
         super();
      }
      
      override public function constructor() : void
      {
         super.constructor();
         fireDelay = 300;
      }
      
      override public function findTarget() : void
      {
         target = getBiggestAlive(GameplayScene.allEnemies,quadRange);
      }
      
      override public function shot() : void
      {
         var _loc1_:Rocket = Lib.loadObject(rocketType) as Rocket;
         g.frame = 1;
         _loc1_.x = x_Global;
         _loc1_.y = y_Global;
         _loc1_.target = target;
         _loc1_.xSpeed = rockPhase * g.sin_Global;
         _loc1_.ySpeed = rockPhase * -g.cos_Global;
         rockPhase = -rockPhase;
         _loc1_.r = g.r;
         _loc1_.damage = damage;
         GameplayScene.bullets.addChild(_loc1_);
         Sounder.snd(_loc1_.launchSnd);
      }
   }
}

