package gameObjects.scenes
{
   import engine.MScene;
   import engine.achievements.AchievementButton;
   import engine.system.Settings;
   
   public class WinRoom extends MScene
   {
      
      public function WinRoom()
      {
         super();
      }
      
      override public function onShow() : void
      {
         AchievementButton.giveIt("WINNER");
         Settings.write("unlimMode",true);
      }
   }
}

