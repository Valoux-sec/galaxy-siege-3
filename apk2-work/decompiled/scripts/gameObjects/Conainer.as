package gameObjects
{
   import gameObjects.scenes.GameplayScene;
   import gameObjects.scenes.Hangar;
   
   public class Conainer extends Resource
   {
      
      public function Conainer()
      {
         super();
      }
      
      override public function onTake() : void
      {
         Hangar.containersCount++;
         GameplayScene.containerTaked = true;
      }
   }
}

