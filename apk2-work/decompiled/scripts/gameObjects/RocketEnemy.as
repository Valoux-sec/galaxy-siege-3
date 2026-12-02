package gameObjects
{
   import gameObjects.scenes.GameplayScene;
   
   public class RocketEnemy extends Rocket
   {
      
      public function RocketEnemy()
      {
         super();
      }
      
      override public function refindTarget() : void
      {
         target = target.getBiggestAlive(GameplayScene.allFriends,100000);
      }
   }
}

