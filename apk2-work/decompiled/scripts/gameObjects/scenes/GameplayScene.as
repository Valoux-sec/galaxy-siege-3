package gameObjects.scenes
{
   import engine.FlyText;
   import engine.Lib;
   import engine.MDisplayObject;
   import engine.MDisplayObjectContainer;
   import engine.MEngine;
   import engine.MFillSprite;
   import engine.MMovieClip;
   import engine.MScene;
   import engine.MSprite;
   import engine.MStage;
   import engine.MTextField;
   import engine.ads.GoogleAnality;
   import engine.sound.Music;
   import engine.sound.Sounder;
   import engine.system.MLocale;
   import engine.system.Settings;
   import engine.system.formatPoints;
   import engine.system.stepTo;
   import gameObjects.BG_oject;
   import gameObjects.Bullet;
   import gameObjects.ElectroWave;
   import gameObjects.Enemy;
   import gameObjects.GalaxyRecord;
   import gameObjects.MapSelector;
   import gameObjects.Module;
   import gameObjects.Resource;
   import gameObjects.ResultsPanel;
   import gameObjects.Ship;
   import gameObjects.ShipDuty;
   import gameObjects.Soplo;
   import gameObjects.Unit;
   import gameObjects.boss.Boss;
   
   public class GameplayScene extends MScene
   {
      
      public static var levelLen:Number;
      
      public static var levelIrons:int;
      
      public static var levelStars:int;
      
      public static var levelIronMinDist:Number;
      
      public static var prevLevelIronMinDist:Number;
      
      public static var levelStarsMinDist:Number;
      
      public static var prevLevelStarsMinDist:Number;
      
      public static var containerTaked:Boolean;
      
      public static var SPEED:Number = 0.5;
      
      public static var timeElapsed:int;
      
      public static var diesCount:int;
      
      public static var currentLevel:int = 0;
      
      public static var instance:GameplayScene;
      
      public static var time:int;
      
      public static var sublayer:MDisplayObjectContainer;
      
      public static var drones:MDisplayObjectContainer;
      
      public static var enemy:MDisplayObjectContainer;
      
      public static var bullets:MDisplayObjectContainer;
      
      public static var resources:MDisplayObjectContainer;
      
      public static var ship:Ship;
      
      public static var bossInstance:Boss;
      
      public static var currentDistance:Number;
      
      public static var maxDistance:Number = 0;
      
      private static var recordShowed:Boolean;
      
      public static var maxFuel:Number = 24;
      
      public static var fuel:Number;
      
      private static var _tryas:Number = 0;
      
      public static var levelShift:Number = 0;
      
      private static var needInit:Boolean = false;
      
      private static var bossSpawned:Boolean;
      
      private static var evacuationTipShowed:Boolean;
      
      private static var popup:MMovieClip;
      
      private static var musNum:int = 0;
      
      private static var allEnemiesNames:Array;
      
      public static var winned:Boolean;
      
      public static var spawns:Array = [];
      
      public static var allEnemies:Array = [];
      
      public static var allFriends:Array = [];
      
      public var fuelBar:MSprite;
      
      public var shipMarker:MSprite;
      
      public var distMarker:MSprite;
      
      public var planetsLayer:MDisplayObjectContainer;
      
      public var layer:MDisplayObjectContainer;
      
      public var starsCounter:MTextField;
      
      public var ironCounter:MTextField;
      
      public var distCounter:MTextField;
      
      public var bg:MFillSprite;
      
      public var bg2:MFillSprite;
      
      public var controlHelp:MMovieClip;
      
      private var results:ResultsPanel;
      
      private var winCounter:int;
      
      public function GameplayScene()
      {
         super();
      }
      
      public static function aplyLevelSettings() : void
      {
         var _loc1_:MapSelector = MapScene.getCurrentPlanet();
         levelIronMinDist = _loc1_.levelIronMinDist;
         levelIrons = _loc1_.levelIrons;
         if(Hangar.unlimMode)
         {
            levelLen = 1.7976931348623157e+308;
         }
         else
         {
            levelLen = _loc1_.g_len;
         }
         if(_loc1_.levelStars < 1)
         {
            _loc1_.levelStars = 3;
            _loc1_.levelStarsMinDist = 0;
         }
         levelStars = _loc1_.levelStars;
         levelStarsMinDist = _loc1_.levelStarsMinDist;
         containerTaked = _loc1_.containerTaked;
         maxDistance = _loc1_.maxDistance;
      }
      
      public static function tryas(param1:int) : void
      {
         if(param1 > _tryas)
         {
            _tryas = param1;
         }
      }
      
      private static function gerClosestResource(param1:int) : Number
      {
         var _loc3_:Number = 10000000;
         for each(var _loc2_:Resource in resources.childrens)
         {
            if(_loc2_.type == param1)
            {
               if(_loc2_.spawnDist > -0.5)
               {
                  if(_loc3_ > _loc2_.spawnDist)
                  {
                     _loc3_ = _loc2_.spawnDist;
                  }
               }
            }
         }
         return _loc3_;
      }
      
      public static function retire() : void
      {
         var _loc1_:Number = NaN;
         if(!Unit.teleportationTime)
         {
            if(levelIronMinDist > 9000000)
            {
               _loc1_ = gerClosestResource(0);
               if(_loc1_ < 9000000)
               {
                  levelIronMinDist = _loc1_;
               }
               else
               {
                  levelIronMinDist = prevLevelIronMinDist;
               }
            }
            if(levelStarsMinDist > 9000000)
            {
               _loc1_ = gerClosestResource(1);
               if(_loc1_ < 9000000)
               {
                  levelStarsMinDist = _loc1_;
               }
               else
               {
                  levelStarsMinDist = prevLevelStarsMinDist;
               }
            }
            Unit.teleportationTime = true;
            Hangar.needElectro = true;
            if(Hangar.unlimMode)
            {
               instance.showResults();
               ElectroWave.aply(0,0);
            }
            else
            {
               ElectroWave.aply(0,0,MStage.closeCurrentScene);
            }
         }
      }
      
      public static function bgSetup() : void
      {
         MStage.currentScene.bgR = 0;
         MStage.currentScene.bgG = 0;
         MStage.currentScene.bgB = 0;
      }
      
      public static function spawnRing(param1:Number, param2:Number) : void
      {
         var _loc3_:MMovieClip = Lib.loadObject("ring") as MMovieClip;
         _loc3_.x = param1;
         _loc3_.y = param2;
         instance.addChild(_loc3_);
      }
      
      public static function spawnSplash(param1:Number, param2:Number, param3:int) : void
      {
         var _loc4_:Star = null;
         while(param3 > 0)
         {
            _loc4_ = Lib.loadObject("splash");
            _loc4_.x = param1 - 5 + Math.random() * 10;
            _loc4_.y = param2 - 5 + Math.random() * 10;
            _loc4_.xSpeed = -15 + Math.random() * 30;
            _loc4_.ySpeed = -15 + Math.random() * 30;
            instance.addChild(_loc4_);
            param3--;
         }
      }
      
      public static function startBattle() : void
      {
         Module.dragTime = false;
         needInit = true;
         MStage.showItSceneNow("level1");
      }
      
      public static function hidePopup() : void
      {
         if(popup && popup.parent)
         {
            popup.remove();
            popup = null;
         }
      }
      
      public static function showPopup(param1:String) : void
      {
         var _loc4_:MTextField = null;
         if(winned || Unit.teleportationTime)
         {
            return;
         }
         var _loc2_:Array = param1.split("\r");
         var _loc5_:int = 1;
         if(!popup)
         {
            popup = Lib.loadObject("popup") as MMovieClip;
         }
         for each(var _loc3_:String in _loc2_)
         {
            _loc4_ = popup.getChildrenByName("txt" + _loc5_) as MTextField;
            _loc4_.setText(_loc3_);
            _loc5_++;
         }
         while(_loc5_ <= 4)
         {
            _loc4_ = popup.getChildrenByName("txt" + _loc5_) as MTextField;
            _loc4_.setText("");
            _loc5_++;
         }
         instance.addChild(popup);
         Sounder.snd(16);
      }
      
      public static function showEvacuationTip() : void
      {
         var _loc1_:MMovieClip = null;
         if(!evacuationTipShowed && !winned)
         {
            _loc1_ = Lib.loadObject("evacTip") as MMovieClip;
            instance.addChild(_loc1_);
            evacuationTipShowed = true;
         }
      }
      
      public static function resultsOk() : void
      {
         instance.results.ok();
         if(!Hangar.unlimMode)
         {
            MStage.showItSceneLater("mapScreen");
            if(bossInstance && bossInstance.name == "boss_9")
            {
               MStage.showItSceneLater("credits");
               MStage.showItSceneLater("winroom");
            }
         }
         MStage.closeCurrentScene();
      }
      
      public static function spawnExlpodeBig(param1:Number, param2:Number) : void
      {
         Sounder.snd(50);
         var _loc3_:MMovieClip = Lib.loadObject("explode_big") as MMovieClip;
         _loc3_.x = param1;
         _loc3_.y = param2;
         _loc3_.r = Math.random() * 6.283185307179586;
         instance.addChild(_loc3_);
      }
      
      public static function spawnMeleScratch(param1:Number, param2:Number) : void
      {
         var _loc3_:MMovieClip = Lib.loadObject("melescratch") as MMovieClip;
         _loc3_.x = param1;
         _loc3_.y = param2;
         _loc3_.r = Math.random() * 6.283185307179586;
         instance.addChild(_loc3_);
      }
      
      public static function spawnExlpodeBigGreen(param1:Number, param2:Number) : void
      {
         Sounder.snd(49);
         var _loc3_:MMovieClip = Lib.loadObject("explode_big_g") as MMovieClip;
         _loc3_.x = param1;
         _loc3_.y = param2;
         _loc3_.r = Math.random() * 6.283185307179586;
         instance.addChild(_loc3_);
      }
      
      public static function spawnExlpodeVeryBig(param1:Number, param2:Number) : void
      {
         var _loc3_:Number = NaN;
         var _loc6_:MMovieClip = null;
         var _loc5_:Number = NaN;
         var _loc4_:Number = NaN;
         _loc3_ = 0;
         while(_loc3_ < 6.283185307179586)
         {
            _loc6_ = Lib.loadObject("explode_big2_g") as MMovieClip;
            _loc5_ = Math.sin(_loc3_);
            _loc4_ = Math.cos(_loc3_);
            _loc6_.x = param1 + _loc4_ * 60;
            _loc6_.y = param2 + _loc5_ * 60;
            _loc6_.xSpeed = _loc4_ * 10;
            _loc6_.ySpeed = _loc5_ * 10;
            _loc6_.r = Math.random() * 6.283185307179586;
            instance.addChild(_loc6_);
            _loc3_ += 0.314;
         }
         Sounder.snd(20);
         tryas(50);
      }
      
      public static function spawnExlpodeMid(param1:Number, param2:Number) : void
      {
         Sounder.snd(51);
         var _loc3_:MMovieClip = Lib.loadObject("explode_mid") as MMovieClip;
         _loc3_.x = param1;
         _loc3_.y = param2;
         instance.addChild(_loc3_);
      }
      
      public static function shootPlasma(param1:Number, param2:Number, param3:Unit, param4:int) : void
      {
         var _loc5_:Bullet = Lib.loadObject("plasma") as Bullet;
         _loc5_.init(param1,param2,param3,param4);
         bullets.addChild(_loc5_);
      }
      
      public static function shootBullet(param1:Number, param2:Number, param3:Unit, param4:int) : void
      {
         var _loc5_:Bullet = Lib.loadObject("bullet") as Bullet;
         _loc5_.init(param1,param2,param3,param4);
         bullets.addChild(_loc5_);
      }
      
      public static function spawnResource(param1:String, param2:Number, param3:Number = -15) : Resource
      {
         var _loc4_:Resource = Lib.loadObject(param1);
         _loc4_.init(param2,param3);
         resources.addChild(_loc4_);
         return _loc4_;
      }
      
      public static function startNewGameSafe() : void
      {
         if(!MEngine.texturesCheck())
         {
            if(continuePossible())
            {
               MStage.showQuestion(MLocale.g("SUREENEW_TITLE"),MLocale.g("SUREENEW_TEXT"),MLocale.g("YES"),startNewGame,MLocale.g("NO"));
            }
            else
            {
               startNewGame();
            }
         }
      }
      
      public static function startOrContinueGame() : void
      {
         if(!MEngine.texturesCheck())
         {
            if(continuePossible())
            {
               continueGame();
            }
            else
            {
               startNewGame();
            }
         }
      }
      
      public static function startNewGame() : void
      {
         Hangar.unlimMode = false;
         Settings.clearAll();
         SceneBase.reset();
         timeElapsed = 0;
         currentLevel = 0;
         Hangar.currentPlanet = "level1";
         aplyLevelSettings();
         showHangar();
      }
      
      public static function restartLevel() : void
      {
         if(MStage.currentScene is GameplayScene)
         {
            MStage.showItSceneLater(MStage.currentScene.nameInLib);
         }
         else
         {
            showHangar();
         }
      }
      
      public static function continueGame() : void
      {
         if(Hangar.instance)
         {
            MStage.showItSceneNow(Hangar.instance);
         }
         else
         {
            Hangar.needLoading = true;
            showHangar();
         }
      }
      
      public static function continuePossible() : Boolean
      {
         return SceneBase.currentScene || Settings.read("currentLevel",-1) != -1;
      }
      
      public static function clearProgress() : void
      {
         Settings.clearAll();
         SceneBase.currentScene = null;
         SceneBase.reset();
      }
      
      public static function showHangar() : void
      {
         MStage.showItSceneNow("hangar");
      }
      
      override public function constructor() : void
      {
         needInit = true;
         popup = null;
         evacuationTipShowed = false;
      }
      
      override public function onHide() : void
      {
         Module.gameTime = false;
         levelShift = 0;
      }
      
      override public function onShow() : void
      {
         allEnemiesNames = null;
         musNum = musNum + 1;
         music_intro = 7 + (musNum & 1);
         distMarker.visible = !Hangar.unlimMode;
         shipMarker.visible = !Hangar.unlimMode;
         distCounter.visible = Hangar.unlimMode;
         Shop.initShop();
         MapScene.initMap();
         bg2 = bg.getChildrenByName("mask") as MFillSprite;
         levelShift = SPEED;
         updateIronCounter();
         updateStarsCounter();
         Module.gameTime = true;
         Module.dragTime = false;
         ship = layer.getChildrenByName("ship") as Ship;
         SceneBase.playerShip = ship;
         resources = layer.getChildrenByName("resources") as MDisplayObjectContainer;
         bullets = layer.getChildrenByName("bullets") as MDisplayObjectContainer;
         enemy = layer.getChildrenByName("enemy") as MDisplayObjectContainer;
         drones = layer.getChildrenByName("drones") as MDisplayObjectContainer;
         sublayer = layer.getChildrenByName("sublayer") as MDisplayObjectContainer;
         planetsLayer = bg.getChildrenByName("planetsLayer") as MDisplayObjectContainer;
         GameplayScene.bgSetup();
         if(needInit)
         {
            aplyLevelSettings();
            if(!Hangar.unlimMode)
            {
               MapGeneretor.makeSpawnMap();
            }
            else
            {
               Random.seed(Hangar.SEED);
            }
            prevLevelIronMinDist = levelIronMinDist;
            prevLevelStarsMinDist = levelStarsMinDist;
            levelIronMinDist = 10000000;
            levelStarsMinDist = 10000000;
            winCounter = 0;
            winned = false;
            bossInstance = null;
            bossSpawned = false;
            levelShift = 0.25;
            Unit.teleportationTime = false;
            recordShowed = false;
            Soplo.off = false;
            currentDistance = 0;
            needInit = false;
            time = 0;
            ship.load();
            maxFuel = ship.getMaxFuel();
            ship.arangeModules();
            allEnemies.length = 0;
            allFriends.length = 0;
            allFriends = allFriends.concat(ship.allModules);
            if(currentLevel == 0)
            {
               addDuty("rocketDuty",0,-80);
               addDuty("laserDuty",750,80);
            }
            layer.addChild(Lib.loadObject("foreground"));
            makeBG();
            fuel = maxFuel;
            FlyText.flyText(MLocale.g(Hangar.currentPlanet),820 / 2,480 / 2,"vipText");
         }
         instance = this;
      }
      
      private function makeBG() : void
      {
         Random.seed(Hangar.SEED + currentLevel * 10);
         addBGObj("bg_planet1",0.2);
         addBGObj("bg_planet2",0.2);
         addBGObj("bg_planet2",0.7);
         addBGObj("bg_planet1",1.2);
      }
      
      private function addBGObj(param1:String, param2:Number) : void
      {
         var _loc3_:BG_oject = Lib.loadObject(param1) as BG_oject;
         _loc3_.x = Random.g() % 750 - 375;
         _loc3_.y = Random.g() % 480 - 240;
         _loc3_.scale = (1 + Random.g() % 480 / 480) * param2;
         planetsLayer.addChild(_loc3_);
      }
      
      public function addDuty(param1:String, param2:Number, param3:Number) : void
      {
         Sounder.snd(22);
         var _loc4_:ShipDuty = Lib.loadObject(param1) as ShipDuty;
         _loc4_.x = param2;
         _loc4_.y = 530;
         _loc4_.keepX = param3;
         _loc4_.module.landing();
         enemy.addChild(_loc4_);
         _loc4_.recalcGlobals();
         allFriends.push(_loc4_.module);
      }
      
      private function getLevelNum() : int
      {
         var _loc1_:String = (MStage.currentScene as GameplayScene).nameInLib;
         _loc1_ = _loc1_.replace("level","");
         return parseInt(_loc1_);
      }
      
      override public function update() : void
      {
         var _loc3_:Number = NaN;
         var _loc5_:MDisplayObject = null;
         var _loc1_:GalaxyRecord = null;
         var _loc2_:SpawnInfo = null;
         if(controlHelp)
         {
            _loc3_ = Math.abs(ship.x - 375);
            if(Settings.read("CTRLHELPNEED",false) || _loc3_ > 100)
            {
               controlHelp.remove();
               Settings.write("CTRLHELPNEED",true);
            }
         }
         if(winned)
         {
            if(!bossInstance || bossInstance.currentHP < 1)
            {
               winCounter = winCounter + 1;
               if(winCounter >= 200)
               {
                  if(winCounter == 201)
                  {
                     Music.playMusic(14,0);
                  }
                  if(winCounter == 300)
                  {
                     _loc5_ = Lib.loadObject("congratBG");
                     planetsLayer.addChild(_loc5_);
                     _loc5_.recalcGlobals();
                  }
                  if(winCounter == 340)
                  {
                     showResults();
                  }
                  if(winCounter < 430)
                  {
                     ship.ySpeed += 0.04;
                     levelShift = stepTo(levelShift,2,0.07);
                  }
                  else
                  {
                     levelShift = stepTo(levelShift,0,0.008);
                  }
               }
               if(!Hangar.unlimMode)
               {
                  hideUIobjects();
               }
            }
         }
         if(fuel > 0)
         {
            fuel -= 0.01;
            if(fuel <= 0 && !winned)
            {
               GameplayScene.showPopup(MLocale.g("OUTOFFUEL"));
               GameplayScene.showEvacuationTip();
            }
         }
         if(!bossInstance && fuel > 0 && !Unit.teleportationTime && !Module.disabled)
         {
            levelShift = stepTo(levelShift,SPEED,0.003);
         }
         else
         {
            levelShift *= 0.99;
         }
         currentDistance += levelShift;
         if(currentDistance > maxDistance)
         {
            maxDistance = currentDistance;
         }
         if(distCounter.visible)
         {
            distCounter.setText(formatPoints(currentDistance / 10,"") + " m");
         }
         shipMarker.y = 303 - 110 * Math.min(1,currentDistance / levelLen);
         distMarker.y = 303 - 110 * Math.min(1,maxDistance / levelLen);
         if(!recordShowed)
         {
            if(int(maxDistance - currentDistance) == 340)
            {
               _loc1_ = Lib.loadObject("galaxyrecord") as GalaxyRecord;
               layer.addChildAt(_loc1_,0);
               recordShowed = true;
            }
         }
         bg.y_shift_speed = -levelShift / 140;
         bg2.y_shift_speed = -levelShift / 70;
         var _loc4_:Number = 25.5 * fuel / maxFuel;
         fuelBar.scaleY = _loc4_ / 2;
         fuelBar.y = 380 - _loc4_;
         if(_tryas > 0)
         {
            layer.y = Math.sin(_tryas) * _tryas * 0.2;
            _tryas -= 1.2;
         }
         else
         {
            layer.y = 0;
         }
         timeElapsed = timeElapsed + 1;
         time = time + 1;
         Unit.phase++;
         if(currentDistance >= levelLen)
         {
            if(!bossSpawned)
            {
               bossSpawned = true;
               spawnBoss();
            }
            else if(bossInstance)
            {
               if(bossInstance.currentHP <= 1)
               {
                  win();
               }
            }
            else if(allEnemies.length <= 0 && ship.cabin.currentHP > 0)
            {
               win();
            }
         }
         if(Hangar.unlimMode)
         {
            spawnUnlimitLevel();
         }
         else
         {
            _loc2_ = spawns[0];
            while(_loc2_ && _loc2_.dist <= currentDistance)
            {
               _loc2_ = spawns.shift();
               if(!_loc2_)
               {
                  break;
               }
               if(_loc2_.type == 0)
               {
                  spawnEnemy(_loc2_.n,_loc2_.x);
               }
               else
               {
                  spawnResource(_loc2_.n,_loc2_.x);
               }
            }
         }
      }
      
      private function spawnUnlimitLevel() : void
      {
         var _loc1_:Number = NaN;
         var _loc3_:Number = NaN;
         var _loc2_:int = 0;
         if(!allEnemiesNames)
         {
            allEnemiesNames = Lib.getObjectsList("enmr_");
            allEnemiesNames.sort();
         }
         if(Math.random() < 0.002)
         {
            spawnResource("res_fuel",Math.random() * 650 + 50);
         }
         if(Math.random() < 0.0012)
         {
            spawnResource("res_star",Math.random() * 650 + 50);
         }
         if(Math.random() < 0.00001)
         {
            spawnResource("res_cont",Math.random() * 650 + 50);
         }
         var _loc4_:Number = 0.02 + currentDistance / 500000;
         _loc4_ = _loc4_ - Math.min(0.02,Math.cos(currentDistance / 180) * 0.1);
         if(Math.random() < _loc4_)
         {
            _loc1_ = 1;
            _loc1_ += currentDistance / 800;
            _loc3_ = Math.random();
            _loc3_ *= _loc3_ * _loc3_;
            _loc2_ = _loc3_ * _loc1_;
            _loc2_ += _loc1_;
            if(_loc2_ < 0)
            {
               _loc2_ = 0;
            }
            else if(_loc2_ >= allEnemiesNames.length)
            {
               _loc2_ = allEnemiesNames.length - 1;
            }
            spawnEnemy(allEnemiesNames[_loc2_],Math.random() * 650 + 50);
         }
      }
      
      public function win() : void
      {
         if(!winned)
         {
            GoogleAnality.trackEvent("Kill","Boss",MapScene.getCurrentPlanet().g_boss);
            winned = true;
         }
      }
      
      private function spawnEnemy(param1:String, param2:Number) : void
      {
         var _loc3_:Enemy = Lib.loadObject(param1) as Enemy;
         enemy.addChild(_loc3_);
         _loc3_.init(param2);
      }
      
      private function spawnBoss() : void
      {
         var _loc1_:Enemy = null;
         if(MapScene.getCurrentPlanet().g_boss)
         {
            bossInstance = Lib.loadObject(MapScene.getCurrentPlanet().g_boss) as Boss;
            bossInstance.ySpeed = 4;
            if(bossInstance.name == "boss_9")
            {
               Music.playMusic(53,4);
            }
            else
            {
               Music.playMusic(5,4);
            }
            music_volume = 1;
            sublayer.addChild(bossInstance);
            bossInstance.init(375);
            for each(var _loc2_:MDisplayObject in enemy.childrens)
            {
               _loc1_ = _loc2_ as Enemy;
               if(_loc1_)
               {
                  _loc1_.ySpeed = 10;
                  _loc1_.xSpeed = (_loc1_.x - 375) / 40;
               }
            }
            GameplayScene.drones.addChild(Lib.loadObject("boss_hpbar"));
         }
      }
      
      public function hideUIobjects() : void
      {
         for each(var _loc1_:MDisplayObject in childrens)
         {
            if(_loc1_ != bg && _loc1_ != layer && _loc1_ != results)
            {
               if(_loc1_.x < 325)
               {
                  _loc1_.x -= 3;
               }
               else
               {
                  _loc1_.x += 3;
               }
            }
         }
      }
      
      public function showResults() : void
      {
         results = Lib.loadObject("results") as ResultsPanel;
         addChild(results);
      }
      
      public function updateStarsCounter() : void
      {
         starsCounter.setText(Hangar.stars.toString());
      }
      
      public function updateIronCounter() : void
      {
         ironCounter.setText(Hangar.iron.toString());
      }
   }
}

