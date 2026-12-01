package gameObjects.scenes
{
   import engine.FlyText;
   import engine.Lib;
   import engine.MButton;
   import engine.MDisplayObject;
   import engine.MDisplayObjectContainer;
   import engine.MEngine;
   import engine.MFillSprite;
   import engine.MScene;
   import engine.MSprite;
   import engine.MStage;
   import engine.MTextField;
   import engine.MTileGrid;
   import engine.ads.GoogleAnality;
   import engine.sound.Music;
   import engine.sound.Sounder;
   import engine.system.Keys;
   import engine.system.MLocale;
   import engine.system.Settings;
   import engine.tween.HideTween;
   import gameObjects.Alien;
   import gameObjects.Background;
   import gameObjects.DescriptionFrame;
   import gameObjects.Flash;
   import gameObjects.Gun;
   import gameObjects.Module;
   import gameObjects.Resource;
   import gameObjects.Ship;
   import gameObjects.ShipWave;
   import gameObjects.TargetPointer;
   import generators.AlienBaseGenerator;
   
   public class GameplayScene extends MScene
   {
      
      public static var maxCompletedLevelNum:int = 0;
      
      public static var completedLevelX:int = 0;
      
      public static var completedLevelY:int = 0;
      
      public static var currentLevelX:int = 0;
      
      public static var currentLevelY:int = 0;
      
      public static var currentScene:GameplayScene;
      
      public static var time:int;
      
      public static const MAXLEVEL:int = 127;
      
      public static var mainLayer:MDisplayObjectContainer;
      
      public static var layerY:Number;
      
      public static var mapGrid:MTileGrid;
      
      public static var map:Vector.<Vector.<Boolean>>;
      
      public static var ship:Ship;
      
      public static var SEED:Number;
      
      public static var lockScreenCounter:int;
      
      public static var boundLeft:Number;
      
      public static var boundRight:Number;
      
      public static var boundUp:Number;
      
      public static var boundDown:Number;
      
      public static var shipStartX:Number;
      
      public static var shipStartY:Number;
      
      public static var alienLairX:Number;
      
      public static var alienLairY:Number;
      
      private static var _ccR:int = -100;
      
      private static var _ccG:int = -100;
      
      private static var _ccB:int = -100;
      
      public static var showedCrystals:int;
      
      private static var _gameIsEnded:Boolean;
      
      public static var triesCounter:int;
      
      public static var score:int;
      
      private static var tryasPow:Number = 0;
      
      public static var W:int;
      
      public static var H:int;
      
      public static var xSpeed:Number = 0;
      
      public static var ySpeed:Number = 0;
      
      private static var fuelBarSize:Number;
      
      public static var seedShift:int = 266226;
      
      public var backBtn:MButton;
      
      public var bg:Background;
      
      public var layer:MDisplayObjectContainer;
      
      public var crys:MTextField;
      
      public var bgGround:MFillSprite;
      
      public var debug:MSprite;
      
      public var f_top:MSprite;
      
      public var f_bar:MSprite;
      
      public var descFrame:DescriptionFrame;
      
      private var needInit:Boolean = false;
      
      public function GameplayScene()
      {
         super();
      }
      
      public static function get crystalsR() : int
      {
         return _ccR / -3 - 9;
      }
      
      public static function set crystalsR(param1:int) : void
      {
         _ccR = (param1 + 9) * -3;
      }
      
      public static function get crystalsG() : int
      {
         return _ccG / -5 - 9;
      }
      
      public static function set crystalsG(param1:int) : void
      {
         _ccG = (param1 + 9) * -5;
      }
      
      public static function get crystalsB() : int
      {
         return _ccB / -5 - 9;
      }
      
      public static function set crystalsB(param1:int) : void
      {
         _ccB = (param1 + 9) * -5;
      }
      
      public static function takeLootToHAngar() : void
      {
      }
      
      public static function generate() : void
      {
         SEED = xyToSeed(currentLevelX,currentLevelY);
         Alien.loseControll = false;
         Galaxy.generate(currentLevelX,currentLevelY);
         Wave.init(SEED);
         currentScene.bg.seed(SEED);
         currentScene.scale = 1;
         currentScene.x = 0;
         currentScene.y = 0;
         var _loc1_:Number = 0;
         while(_loc1_ < 2500)
         {
            if(isGround(_loc1_,_loc1_))
            {
               break;
            }
            _loc1_ += 50;
         }
         ship.x = shipStartX;
         ship.y = shipStartY;
         currentScene.layer.x = 375 - ship.x;
         layerY = 240 - ship.y;
         FlyText.flyText(Galaxy.name,820 / 2,480 / 2,"vipText");
      }
      
      public static function set gameIsEnded(param1:Boolean) : void
      {
         _gameIsEnded = param1;
         Unit.setMaxDelayToAll();
      }
      
      public static function get gameIsEnded() : Boolean
      {
         return _gameIsEnded;
      }
      
      public static function playWinMusic() : void
      {
         Music.resetPosition(10,0);
         Music.playMusic(10,0);
      }
      
      public static function win() : void
      {
         MainMenu.rateboxShow();
         currentScene.descFrame.hide();
         currentScene.descFrame.getChildrenByName("help").remove();
         Alien.killAll();
         completeLevel(currentLevelX,currentLevelY);
         var _loc2_:Boolean = true;
         gameObjects.scenes.GameplayScene._gameIsEnded = _loc2_;
         .Unit.setMaxDelayToAll();
         var _loc1_:Boolean = true;
         if(_loc1_)
         {
            HideTween.hideIt(currentScene.backBtn);
         }
         GoogleAnality.trackEvent("system","win","level_X" + currentLevelX + "_Y" + currentLevelY,triesCounter);
         triesCounter = 0;
      }
      
      public static function settingsPrefix(param1:int, param2:int) : String
      {
         return param1.toString(16) + "|" + param2.toString(16);
      }
      
      private static function saveLevel() : void
      {
         var _loc1_:Array = null;
         var _loc3_:String = null;
         if(getCurrentLevelNum() != 0)
         {
            _loc1_ = [];
            for each(var _loc2_:Resource in Resource.all)
            {
               _loc3_ = _loc2_.x.toFixed() + "," + _loc2_.y.toFixed();
               if(_loc2_.name)
               {
                  _loc3_ += "," + _loc2_.name;
               }
               _loc1_.push(_loc3_);
            }
            if(_loc1_.length == 0)
            {
               Settings.write(settingsPrefix(currentLevelX,currentLevelY) + "_rs","empty");
            }
            else
            {
               Settings.write(settingsPrefix(currentLevelX,currentLevelY) + "_rs",_loc1_.join("#"));
            }
         }
      }
      
      public static function resourcesIsSaved(param1:int, param2:int) : Boolean
      {
         return Settings.read(settingsPrefix(param1,param2) + "_rs");
      }
      
      private static function loadResources() : void
      {
         var _loc1_:Array = null;
         var _loc3_:String = Settings.read(settingsPrefix(currentLevelX,currentLevelY) + "_rs");
         if(!_loc3_ || _loc3_ == "empty")
         {
            return;
         }
         var _loc2_:Array = _loc3_.split("#");
         for each(_loc3_ in _loc2_)
         {
            _loc1_ = _loc3_.split(",");
            _loc3_ = _loc1_[2];
            spawnResource(parseInt(_loc1_[0]),parseInt(_loc1_[1]),_loc3_);
         }
      }
      
      private static function clearSaving(param1:int, param2:int) : void
      {
         Settings.clear(settingsPrefix(param1,param2) + "_rs");
      }
      
      public static function completeLevel(param1:int, param2:int) : void
      {
         clearSaving(param1,param2);
         Settings.write(settingsPrefix(param1,param2) + "c",true);
         completedLevelX = param1;
         completedLevelY = param2;
         recalcMaxCompletedLeve();
         Hangar.save();
      }
      
      public static function recalcMaxCompletedLeve() : void
      {
         maxCompletedLevelNum = Math.max(maxCompletedLevelNum,xyToLevelNum(completedLevelX,completedLevelY));
      }
      
      public static function levelIsCompleted(param1:int, param2:int) : Boolean
      {
         return Settings.read(settingsPrefix(param1,param2) + "c",false);
      }
      
      public static function spawnStar(param1:Number, param2:Number, param3:int = 15) : void
      {
         var _loc4_:Star = null;
         while(param3 > 0)
         {
            _loc4_ = Lib.loadObject("star");
            _loc4_.x = param1 - 5 + Math.random() * 10;
            _loc4_.y = param2 - 5 + Math.random() * 10;
            _loc4_.xSpeed = -15 + Math.random() * 30;
            _loc4_.ySpeed = -15 + Math.random() * 30;
            MStage.currentScene.addChild(_loc4_);
            param3--;
         }
      }
      
      public static function tryas(param1:Number) : void
      {
         if(param1 > tryasPow)
         {
            tryasPow = Math.min(35,param1);
         }
      }
      
      public static function isGround(param1:Number, param2:Number) : Boolean
      {
         if(param1 < 0)
         {
            return false;
         }
         if(param2 < 0)
         {
            return false;
         }
         var _loc3_:int = param1 / 50;
         var _loc4_:int = param2 / 50;
         if(_loc3_ >= W)
         {
            return false;
         }
         if(_loc4_ >= H)
         {
            return false;
         }
         return map[_loc3_][_loc4_];
      }
      
      public static function isGroundLocal(param1:Number, param2:Number) : Boolean
      {
         param1 -= currentScene.layer.x;
         param2 -= currentScene.layer.y;
         if(param1 < 0)
         {
            return false;
         }
         if(param2 < 0)
         {
            return false;
         }
         var _loc3_:int = param1 / 50;
         var _loc4_:int = param2 / 50;
         if(_loc3_ >= W)
         {
            return false;
         }
         if(_loc4_ >= H)
         {
            return false;
         }
         return map[_loc3_][_loc4_];
      }
      
      public static function pointToThisTarget(param1:MDisplayObject) : void
      {
         var _loc2_:TargetPointer = null;
         if(param1 is Unit && (param1 as Unit).isEnemy)
         {
            _loc2_ = Lib.loadObject("pointer_bad") as TargetPointer;
         }
         else
         {
            _loc2_ = Lib.loadObject("pointer_good") as TargetPointer;
         }
         _loc2_.init(param1);
         GameplayScene.currentScene.addChild(_loc2_);
      }
      
      public static function getCurrentLevelNum() : int
      {
         return xyToLevelNum(currentLevelX,currentLevelY);
      }
      
      public static function xyToLevelNum(param1:int, param2:int) : int
      {
         return param1;
      }
      
      public static function xyToSeed(param1:int, param2:int) : int
      {
         return param1 * 17 + param2 * 1825 + seedShift;
      }
      
      public static function showWinPanel() : void
      {
         MStage.currentScene.addChild(Lib.loadObject("win_panel"));
      }
      
      public static function winOkClick() : void
      {
         Hangar.crystals += Galaxy.rewardCrystals;
         goHome(true);
      }
      
      public static function fuelTaked() : Boolean
      {
         ship.currentFuel = Math.min(ship.TOTAL_FUEL,ship.currentFuel + 2);
         return false;
      }
      
      public static function goHome(param1:Boolean = false) : void
      {
         if(!param1 && Boolean(gameObjects.scenes.GameplayScene._gameIsEnded))
         {
            return;
         }
         Music.stop();
         Hangar.needShowEffect = true;
         ShipWave.spawnWave("eff_hideWave");
         var _loc3_:Boolean = true;
         gameObjects.scenes.GameplayScene._gameIsEnded = _loc3_;
         .Unit.setMaxDelayToAll();
         var _loc2_:Flash = Lib.loadObject("splash") as Flash;
         MStage.currentScene.addChild(_loc2_);
      }
      
      public static function continueGame() : void
      {
         if(continuePossible())
         {
            if(!Hangar.currentHangar)
            {
               Hangar.load();
            }
            MStage.showItSceneNow("hangar");
            if(levelIsCompleted(currentLevelX,currentLevelY))
            {
               MStage.showItSceneLater("mapScene");
            }
         }
         else
         {
            startNewGame();
         }
      }
      
      public static function startNewGameSafe() : void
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
      
      public static function continuePossible() : Boolean
      {
         return Hangar.currentHangar || Settings.read("currentLevelX","-") != "-";
      }
      
      public static function reset() : void
      {
         Settings.clearAll();
         Hangar.reset();
         Hangar.load();
         Settings.write("b25-1",true);
         Settings.write("b10-1",true);
      }
      
      public static function startNewGame() : void
      {
         if(MEngine.texturesCheck())
         {
            return;
         }
         reset();
         MStage.showItSceneLater("hangar");
         MStage.closeCurrentScene();
      }
      
      public static function restartLevel() : void
      {
         if(MStage.currentScene is GameplayScene)
         {
            MStage.showItSceneLater(MStage.currentScene.nameInLib);
         }
         else
         {
            startLevel();
         }
      }
      
      public static function startLevel() : void
      {
      }
      
      public static function spawnWave(param1:int, param2:int) : void
      {
      }
      
      public static function spawnExplode(param1:String, param2:Number, param3:Number) : MDisplayObject
      {
         var _loc4_:MDisplayObject = Lib.loadObject(param1);
         _loc4_.x = param2;
         _loc4_.y = param3;
         _loc4_.r = Math.random() * 6.283185307179586;
         GameplayScene.addToBulletsLayer(_loc4_);
         return _loc4_;
      }
      
      public static function spawnResource(param1:Number, param2:Number, param3:String = null) : Resource
      {
         var _loc4_:Resource = null;
         if(!param3)
         {
            if(Math.random() > 0.03)
            {
               _loc4_ = Lib.loadObject("res_C") as Resource;
            }
            else
            {
               switch(int(Math.random() * 3))
               {
                  case 0:
                     _loc4_ = Lib.loadObject("res_R") as Resource;
                     break;
                  case 1:
                     _loc4_ = Lib.loadObject("res_G") as Resource;
                     break;
                  default:
                     _loc4_ = Lib.loadObject("res_B") as Resource;
               }
            }
         }
         else
         {
            _loc4_ = Lib.loadObject(param3) as Resource;
         }
         _loc4_.x = param1;
         _loc4_.y = param2;
         _loc4_.r = 0;
         GameplayScene.addToBulletsLayer(_loc4_);
         _loc4_.addtolist();
         return _loc4_;
      }
      
      public static function callSupport() : void
      {
         var _loc1_:int = (MButton.clickedButton.parent as Module).level;
         Sounder.snd(56);
         currentScene.addChild(Lib.loadObject("supportShip_" + _loc1_));
         var _loc2_:MDisplayObject = Lib.loadObject("supportShip_w");
         _loc2_.x = MButton.clickedButton.parent.x;
         _loc2_.y = MButton.clickedButton.parent.y;
         ship.guns.addChild(_loc2_);
         Module.buttonPressed();
      }
      
      public static function spawnAlienAtSide(param1:String, param2:AlienSettings, param3:int, param4:Number = 0) : void
      {
         var _loc6_:Number = NaN;
         var _loc7_:Number = NaN;
         _loc7_ = -30 + param4;
         _loc6_ = 50 + Random.g() % 650;
         var _loc5_:Alien = spawnAlien(param1,param2,_loc6_,_loc7_);
         _loc5_.r = Random.rnd() * 6.283185307179586;
         _loc5_.xSpeed = Random.rnd() - 0.5;
         _loc5_.ySpeed = Random.rnd() - 0.5;
      }
      
      public static function spawnAlien(param1:String, param2:AlienSettings, param3:Number, param4:Number) : Alien
      {
         var _loc5_:Alien = Lib.loadObject(param1) as Alien;
         _loc5_.HP = param2.HP;
         _loc5_.speed = param2.speed;
         _loc5_.attackSpeed = param2.attackSpeed;
         _loc5_.waweFrequence = param2.waveFrequ;
         _loc5_.wawePower = param2.wavePower;
         _loc5_.range = param2.range;
         _loc5_.damage = param2.damage;
         _loc5_.delay = param2.delay;
         _loc5_.isCamicadze = param2.isCamicadze;
         _loc5_.attackPoint = param2.attackPoint;
         _loc5_.isShooter = param2.isShoot;
         _loc5_.size = param2.size;
         mainLayer.addChild(_loc5_);
         _loc5_.x = param3 - mainLayer.x;
         _loc5_.y = param4 - mainLayer.y;
         _loc5_.init(true);
         return _loc5_;
      }
      
      public static function addToBulletsLayer(param1:MDisplayObject) : void
      {
         param1.x -= mainLayer.x;
         param1.y -= mainLayer.y;
         mainLayer.addChild(param1);
      }
      
      override public function constructor() : void
      {
         needInit = true;
      }
      
      override public function onHide() : void
      {
         var _loc2_:Module = null;
         saveLevel();
         for each(var _loc1_:Unit in Unit.friends)
         {
            if(_loc1_ is Module)
            {
               _loc2_ = _loc1_ as Module;
               Resource.applyCollectedResourcesToBase(_loc2_.loadedItems);
            }
         }
         MainMenu.submit(getCurrentLevelNum());
      }
      
      override public function onShow() : void
      {
         tryasPow = 0;
         mainLayer = layer;
         currentScene = this;
         Module.dragTime = false;
         Gun.lockAll = false;
         mapGrid = layer.getChildrenByName("map") as MTileGrid;
         mapGrid.x = 0;
         mapGrid.y = 0;
         bg.seed(SEED);
         if(needInit)
         {
            switch(getCurrentLevelNum() % 3)
            {
               case 0:
                  music_intro = 9;
                  music_loop = 8;
                  break;
               case 1:
                  music_intro = 61;
                  music_loop = 60;
                  break;
               case 2:
                  music_intro = 58;
                  music_loop = 8;
                  break;
               case 3:
                  music_intro = 61;
                  music_loop = 60;
            }
            var _loc8_:Boolean;
            gameObjects.scenes.GameplayScene._gameIsEnded = _loc8_ = false;
            .Unit.setMaxDelayToAll();
            showedCrystals = -1;
            Unit.clear();
            Resource.clear();
            ship = layer.getChildrenByName("ship") as Ship;
            ship.load();
            for each(var _loc2_:Module in ship.modules.childrens)
            {
               _loc2_.init(false);
            }
            ship.sortModulesByGunLen(ship.modules.childrens);
            ship.ySpeed = -2;
            ship.reclacStats();
            ship.normalize();
            fuelBarSize = ship.TOTAL_FUEL;
            lockScreenCounter = 0;
            xSpeed = 0;
            ySpeed = 0;
            layer.x = 0;
            layerY = 0;
            loadResources();
            generate();
            needInit = false;
            time = 0;
            TargetPointer.resetDelay();
            for each(var _loc1_:Resource in Resource.all)
            {
               if(_loc1_.name == "res_aust" || _loc1_.name == "res_enginer")
               {
                  pointToThisTarget(_loc1_);
               }
            }
            AlienBaseGenerator.generate(getCurrentLevelNum(),alienLairX,alienLairY);
         }
         Module.ship = ship;
      }
      
      private function getLevelNum() : int
      {
         var _loc1_:String = (MStage.currentScene as GameplayScene).nameInLib;
         _loc1_ = _loc1_.replace("level","");
         return parseInt(_loc1_);
      }
      
      override public function update() : void
      {
         var _loc1_:Number = NaN;
         time = time + 1;
         Alien.processGobalTarget();
         if(debug)
         {
            debug.remove();
            debug = null;
         }
         if(ship.currentFuel > 0)
         {
            _loc1_ = ship.currentFuel / fuelBarSize;
            f_top.y = 412 - 58 * _loc1_;
            f_top.scaleY = Math.min(1,_loc1_ * 10);
            f_bar.y = 412 - 27 * _loc1_;
            f_bar.scaleY = 13.5 * _loc1_;
            f_top.visible = true;
            f_bar.visible = true;
         }
         else
         {
            f_top.visible = false;
            f_bar.visible = false;
         }
         if(lockScreenCounter > 0)
         {
            if(Unit.enemies.length == 0)
            {
               lockScreenCounter = lockScreenCounter - 1;
            }
            xSpeed *= 0.98;
            ySpeed *= 0.98;
         }
         else
         {
            xSpeed += -(ship.x + ship.xSpeed * 100 + layer.x - 375) / 90;
            ySpeed += -(ship.y + ship.ySpeed * 100 + layerY - 300) / 90;
            xSpeed *= 0.7;
            ySpeed *= 0.7;
            if(ySpeed < 0)
            {
               ySpeed = 0;
            }
         }
         layer.x += xSpeed;
         layerY += ySpeed;
         if(layerY < -boundDown + 480)
         {
            layerY = -boundDown + 480;
            if(ySpeed < 0)
            {
               ySpeed = 0;
            }
         }
         else if(layerY > -boundUp)
         {
            layerY = -boundUp;
            if(ySpeed > 0)
            {
               ySpeed = 0;
            }
         }
         if(layer.x < -boundRight + 820 + 10)
         {
            layer.x = -boundRight + 820 + 10;
            if(xSpeed < 0)
            {
               xSpeed = 0;
            }
         }
         else if(layer.x > -boundLeft)
         {
            layer.x = -boundLeft;
            if(xSpeed > 0)
            {
               xSpeed = 0;
            }
         }
         if(ship.xSpeed > 0 && ship.x_Global > 820 - ship.width)
         {
            ship.xSpeed += (ship.x_Global - (820 - ship.width)) / -380;
         }
         else if(ship.xSpeed < 0 && ship.x_Global < ship.width)
         {
            ship.xSpeed += (ship.x_Global - ship.width) / -380;
         }
         if(ship.ySpeed > 0 && ship.y_Global > 480 - ship.height)
         {
            ship.ySpeed += (ship.y_Global - (480 - ship.height)) / -380;
         }
         else if(ship.ySpeed < 0 && ship.y_Global < ship.height)
         {
            ship.ySpeed += (ship.y_Global - ship.height) / -380;
         }
         bgGround.x_shift = layer.x / -600;
         bgGround.y = layerY * 0.8 % 600 + 540;
         if(Keys.is_click)
         {
            if(!MButton.downedButton)
            {
               if(MEngine.mouseY < ship.y_Global - 20)
               {
                  Keys.is_up = true;
                  Keys.is_down = false;
               }
               else if(MEngine.mouseY > ship.y_Global + 20)
               {
                  Keys.is_down = true;
                  Keys.is_up = false;
               }
               else
               {
                  Keys.is_down = false;
                  Keys.is_up = false;
               }
               if(MEngine.mouseX < ship.x_Global - 20)
               {
                  Keys.is_left = true;
                  Keys.is_right = false;
               }
               else if(MEngine.mouseX > ship.x_Global + 20)
               {
                  Keys.is_right = true;
                  Keys.is_left = false;
               }
               else
               {
                  Keys.is_right = false;
                  Keys.is_left = false;
               }
            }
         }
         if(tryasPow > 0)
         {
            layer.y = layerY + Math.sin(tryasPow) * tryasPow * 0.2;
            tryasPow -= 1;
         }
         else
         {
            layer.y = layerY;
         }
         var _loc2_:Hangar = Hangar;
         if(gameObjects.scenes.Hangar._gold / -3 - 7 != showedCrystals)
         {
            var _temp_14:* = crys;
            var _loc3_:Hangar = Hangar;
            _temp_14.setText((gameObjects.scenes.Hangar._gold / -3 - 7).toString());
            var _loc4_:Hangar = Hangar;
            showedCrystals = gameObjects.scenes.Hangar._gold / -3 - 7;
         }
         Wave.spawnProcess(Galaxy.mapGenerator.getCurrentPos(-layer.x + 375,-layerY + 400));
      }
      
      override public function onMouseUp(param1:Number, param2:Number) : void
      {
         if(!MButton.overedButton)
         {
            Keys.is_left = false;
            Keys.is_right = false;
            Keys.is_up = false;
            Keys.is_down = false;
         }
      }
   }
}

