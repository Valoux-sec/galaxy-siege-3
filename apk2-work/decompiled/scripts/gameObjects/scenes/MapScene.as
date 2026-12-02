package gameObjects.scenes
{
   import engine.Lib;
   import engine.MButton;
   import engine.MFillSprite;
   import engine.MMovieClip;
   import engine.MScene;
   import engine.MSprite;
   import engine.MStage;
   import engine.MTextField;
   import engine.achievements.MScrollLayer;
   import engine.achievements.MSelectionHighlighter;
   import engine.sound.Sounder;
   import engine.system.MLocale;
   import engine.system.Settings;
   import gameObjects.BG_oject;
   import gameObjects.MapSelector;
   
   public class MapScene extends MScene
   {
      
      public static var instance:MapScene;
      
      public var descT:MTextField;
      
      public var desc1:MTextField;
      
      public var desc2:MTextField;
      
      public var desc3:MTextField;
      
      public var desc4:MTextField;
      
      public var desc5:MTextField;
      
      public var portrait:MSprite;
      
      public var noice:MFillSprite;
      
      public var grid:MFillSprite;
      
      public var highlighter:MSprite;
      
      public var layer:MScrollLayer;
      
      public var bg:MFillSprite;
      
      public var bg2:MFillSprite;
      
      public var bgplanet:BG_oject;
      
      public var selection:MSelectionHighlighter;
      
      public var shipMarker:MMovieClip;
      
      public var shipToX:Number;
      
      public var shipToY:Number;
      
      public var flyBtn:MButton;
      
      public var closeBtn:MButton;
      
      private var flying:Boolean;
      
      private var noicePhase:Number = 0;
      
      private var describedPlanet:MapSelector;
      
      private var prevScrollPos:Number;
      
      private var prevScrollPosY:Number;
      
      public function MapScene()
      {
         super();
      }
      
      public static function initMap() : void
      {
         if(!instance || !instance.layer)
         {
            instance = Lib.loadScene("mapScreen") as MapScene;
            instance.onShow();
         }
      }
      
      public static function getCurrentPlanet() : MapSelector
      {
         if(Hangar.unlimMode)
         {
            Hangar.currentPlanet = "level10";
         }
         initMap();
         return instance.layer.getChildrenByName(Hangar.currentPlanet) as MapSelector;
      }
      
      public static function win(param1:String) : void
      {
         Settings.write(param1,true);
         var _loc2_:MapSelector = instance.layer.getChildrenByName(param1) as MapSelector;
         GameplayScene.currentLevel = Math.max(GameplayScene.currentLevel,_loc2_.tag + 1);
         Hangar.save();
      }
      
      override public function onShow() : void
      {
         GameplayScene.bgSetup();
         instance = this;
         describePlanet(null,true);
         prevScrollPos = layer.x;
         prevScrollPosY = layer.y;
         bg2 = bg.getChildrenByName("mask") as MFillSprite;
         bgplanet = bg.getChildrenByName("bgplanet") as BG_oject;
         shipMarker = layer.getChildrenByName("shipMarker") as MMovieClip;
         highlighter = layer.getChildrenByName("highlighter") as MSprite;
         shipMarker.play();
         noice.visible = false;
         noicePhase = 0;
         MapSelector.onShow();
         var _loc1_:MapSelector = getCurrentPlanet();
         closeBtn.visible = !_loc1_.isCompleted;
         flyBtn.visible = false;
         flying = false;
         if(_loc1_.isCompleted)
         {
            shipMarker.x = _loc1_.x;
         }
         else
         {
            shipMarker.x = _loc1_.x - 50;
         }
         shipMarker.y = _loc1_.y;
         shipToX = shipMarker.x;
         shipToY = shipMarker.y;
         shipMarker.xSpeed = 0;
         shipMarker.ySpeed = 0;
         layer.scrollTo(_loc1_);
         layer.getChildrenByName("lev10link").visible = true;
         layer.getChildrenByName("level10").visible = true;
         layer.fullArea.width = 1517;
         for each(_loc1_ in MapSelector.allPlanets)
         {
            if(_loc1_.parent)
            {
               _loc1_.load();
               if(_loc1_.isUnlocked() && !_loc1_.isCompleted)
               {
                  if(_loc1_.name.indexOf("level") == 0)
                  {
                     highlighter.x = _loc1_.x;
                     highlighter.y = _loc1_.y;
                     return;
                  }
               }
            }
         }
      }
      
      override public function update() : void
      {
         var _loc1_:Number = prevScrollPos - layer.x;
         grid.x_shift += _loc1_ / 100;
         bg.x_shift += _loc1_ / 1000;
         bg2.x_shift += _loc1_ / 500;
         bgplanet.x += _loc1_ / -2;
         prevScrollPos = layer.x;
         _loc1_ = prevScrollPosY - layer.y;
         grid.y_shift += _loc1_ / 100;
         bg.y_shift += _loc1_ / 1000;
         bg2.y_shift += _loc1_ / 500;
         bgplanet.y += _loc1_ / -2;
         prevScrollPosY = layer.y;
         if(noice)
         {
            if(noicePhase > 0)
            {
               noice.alpha = noicePhase;
               noice.visible = true;
               noice.y_shift += Math.random() * 0.02;
               noice.x_shift += Math.random() * 0.02;
               noice.y_repeat = 0.5 + noicePhase * 2;
               noicePhase -= 0.1;
               portrait.scaleY = 1 - noicePhase * 0.6;
            }
            else
            {
               portrait.scaleY = 1;
               noice.visible = false;
            }
         }
         if(flying)
         {
            shipMarker.xSpeed += (shipToX - shipMarker.x) / 200;
            shipMarker.ySpeed += (shipToY - shipMarker.y) / 200;
            shipMarker.xSpeed *= 0.86;
            shipMarker.ySpeed *= 0.86;
            if(Math.abs(shipToX - shipMarker.x) < 0.2)
            {
               if(Math.abs(shipToY - shipMarker.y) < 0.2)
               {
                  flying = false;
                  MStage.closeCurrentScene();
               }
            }
         }
      }
      
      override public function onMouseDown(param1:Number, param2:Number) : void
      {
         if(MButton.overedButton == null)
         {
            describePlanet();
         }
      }
      
      public function flyTo() : void
      {
         Sounder.snd(25);
         Hangar.currentPlanet = describedPlanet.name;
         GameplayScene.aplyLevelSettings();
         shipToX = describedPlanet.x - 60;
         shipToY = describedPlanet.y;
         shipMarker.stop();
         shipMarker.alpha = 1;
         flying = true;
      }
      
      public function describePlanet(param1:MapSelector = null, param2:Boolean = false) : void
      {
         var _loc3_:int = 0;
         if(param1 != describedPlanet || param2)
         {
            describedPlanet = param1;
            selection.select(param1);
            noicePhase = 1.5;
            if(param1)
            {
               descT.setText(MLocale.g(param1.name));
               if(param1.name == "level10")
               {
                  desc1.setText("");
                  desc2.setText("");
                  desc3.setText(MLocale.g("RECORD") + " " + int(param1.maxDistance) + " m");
                  desc4.setText("");
                  desc5.setText("");
               }
               else if(param1.isCompleted)
               {
                  desc1.setText(MLocale.g("THISPLANET"));
                  desc2.setText("");
                  desc3.setText(MLocale.g("ISCAPTURED"));
                  desc4.setText("");
                  desc5.setText("");
               }
               else
               {
                  desc1.setText(MLocale.g("SIZE") + " " + param1.g_len);
                  desc2.setText(MLocale.g("POPULATION") + " " + param1.g_enemyHPCount);
                  desc3.setText(MLocale.g("IRON") + " " + param1.levelIrons);
                  desc4.setText(MLocale.g("STARS") + " " + param1.levelStars);
                  _loc3_ = Math.min(99,param1.maxDistance / param1.g_len * 99);
                  desc5.setText(MLocale.g("COMPLETE") + " " + _loc3_ + "%");
               }
               layer.scrollTo(param1);
               flyBtn.visible = describedPlanet.isFlyable();
            }
            else
            {
               descT.setText("");
               desc1.setText(MLocale.g("CHOOSEPLANET"));
               desc2.setText("");
               desc3.setText(MLocale.g("FORCAPTURE"));
               desc4.setText("");
               desc5.setText("");
               flyBtn.visible = false;
            }
         }
      }
   }
}

