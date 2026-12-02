package gameObjects
{
   import engine.Lib;
   import engine.MMovieClip;
   import engine.sound.Music;
   import engine.sound.Sounder;
   import engine.system.MLocale;
   import gameObjects.scenes.GameplayScene;
   
   public class Cabin extends Module
   {
      
      public function Cabin()
      {
         super();
      }
      
      override public function onDamage(param1:int) : void
      {
         super.onDamage(param1);
         if(param1 > 0)
         {
            GameplayScene.tryas(21);
         }
      }
      
      override public function onDie() : void
      {
         disabled = true;
         Sounder.snd(33,0.5);
         for each(var _loc2_:Module in ship.allModules)
         {
            _loc2_.onDisable();
         }
         Music.stop();
         var _loc1_:MMovieClip = Lib.loadObject("fireUnlim") as MMovieClip;
         _loc1_.x = _loc1_.y = 0;
         addChild(_loc1_);
         GameplayScene.showPopup(MLocale.g("CABINDIE"));
         GameplayScene.showEvacuationTip();
      }
   }
}

