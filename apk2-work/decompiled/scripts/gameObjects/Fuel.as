package gameObjects
{
   import gameObjects.scenes.GameplayScene;
   
   public class Fuel extends Resource
   {
      
      public function Fuel()
      {
         super();
      }
      
      override public function onTake() : void
      {
         GameplayScene.fuel = Math.min(GameplayScene.fuel + 5,GameplayScene.maxFuel);
         Soplo.off = false;
         GameplayScene.hidePopup();
      }
   }
}

