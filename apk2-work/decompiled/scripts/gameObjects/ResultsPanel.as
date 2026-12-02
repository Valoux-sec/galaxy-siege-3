package gameObjects
{
   import engine.MDisplayObject;
   import engine.MDisplayObjectContainer;
   import engine.MMovieClip;
   import engine.MStage;
   import engine.MTextField;
   import engine.ads.RateBoxManager;
   import engine.sound.Sounder;
   import engine.system.MLocale;
   import engine.system.formatPoints;
   import gameObjects.scenes.GameplayScene;
   import gameObjects.scenes.Hangar;
   import gameObjects.scenes.MainMenu;
   import gameObjects.scenes.MapScene;
   
   public class ResultsPanel extends MDisplayObjectContainer
   {
      
      public static var scoresToSubmit:int;
      
      public var сontainer:MMovieClip;
      
      public var iron:MTextField;
      
      public var stars:MTextField;
      
      public var title:MTextField;
      
      private var ironsShow:int;
      
      private var starsShow:int;
      
      private var delay:int;
      
      private var iReward:int;
      
      private var sReward:int;
      
      public function ResultsPanel()
      {
         super();
      }
      
      override public function constructor() : void
      {
         constructInner();
      }
      
      private function constructInner() : void
      {
         var _loc1_:int = 0;
         var _loc2_:MDisplayObject = null;
         MStage.currentScene.music_volume = 1;
         delay = 0;
         ironsShow = 0;
         starsShow = 0;
         iron = сontainer.getChildrenByName("iron") as MTextField;
         stars = сontainer.getChildrenByName("stars") as MTextField;
         title = сontainer.getChildrenByName("title") as MTextField;
         if(Hangar.unlimMode)
         {
            _loc1_ = сontainer.childrens.length - 1;
            while(_loc1_ >= 0)
            {
               _loc2_ = сontainer.childrens[_loc1_];
               if(!_loc2_.name)
               {
                  _loc2_.remove();
               }
               _loc1_--;
            }
            iReward = 0;
            sReward = 0;
            stars.remove();
            iron.x = 375;
            title.setText(MLocale.g("YOURDIST"));
            scoresToSubmit = GameplayScene.currentDistance / 10;
            iron.setText(formatPoints(scoresToSubmit,"") + " m");
            if(Hangar.unlimMode)
            {
               MainMenu.submit(scoresToSubmit);
            }
         }
         else
         {
            iReward = MapScene.getCurrentPlanet().g_iron;
            sReward = MapScene.getCurrentPlanet().g_stars;
            if(MapScene.getCurrentPlanet().g_boss)
            {
               iReward /= 2;
               sReward /= 2;
            }
            iReward += MapScene.getCurrentPlanet().levelIrons;
            sReward += MapScene.getCurrentPlanet().levelStars;
            Hangar.iron += iReward;
            Hangar.stars += sReward;
            stars.setText("0");
            iron.setText("0");
            if(MapScene.getCurrentPlanet().name.indexOf("level") == 0)
            {
               title.setText(MLocale.g("PLANETCAPTURED").replace("%",MLocale.g(MapScene.getCurrentPlanet().name)));
            }
            else
            {
               title.setText(MLocale.g("MISSIONC"));
            }
            MapScene.win(Hangar.currentPlanet);
         }
      }
      
      override public function update() : void
      {
         delay = delay + 1;
         GameplayScene.instance.hideUIobjects();
         if(delay > 150)
         {
            if(ironsShow < iReward)
            {
               delay = delay - 1;
               ironsShow = ironsShow + 1;
               iron.setText(ironsShow.toString());
               Sounder.snd(1);
            }
            if(delay > 185)
            {
               if(starsShow < sReward)
               {
                  delay = delay - 1;
                  starsShow = starsShow + 1;
                  stars.setText(starsShow.toString());
                  Sounder.snd(1);
               }
            }
         }
      }
      
      public function ok() : void
      {
         if(!Hangar.unlimMode)
         {
            stars.setText(sReward.toString());
            iron.setText(iReward.toString());
         }
         RateBoxManager.incrementEvent(0,4);
      }
   }
}

