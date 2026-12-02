package gameObjects
{
   import gameObjects.scenes.GameplayScene;
   
   public class Reactor extends Module
   {
      
      public function Reactor()
      {
         super();
      }
      
      override public function updateLogic() : void
      {
         GameplayScene.fuel = GameplayScene.maxFuel;
      }
   }
}

