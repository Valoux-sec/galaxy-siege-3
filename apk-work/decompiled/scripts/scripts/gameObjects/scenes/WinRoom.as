package gameObjects.scenes
{
   import engine.MScene;
   import engine.achievements.AchievementButton;
   
   public class WinRoom extends MScene
   {
      
      public function WinRoom()
      {
         super();
      }
      
      override public function onShow() : void
      {
         AchievementButton.giveIt("WINNER");
         GameplayScene.reset();
      }
   }
}

