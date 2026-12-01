package gameObjects.scenes
{
   import engine.FlyText;
   import engine.Lib;
   import engine.MButton;
   import engine.MDisplayObject;
   import engine.MDisplayObjectContainer;
   import engine.MEngine;
   import engine.MMovieClip;
   import engine.MScene;
   import engine.MSprite;
   import engine.MStage;
   import engine.MTextField;
   import engine.achievements.AchievementButton;
   import engine.achievements.MScrollLayer;
   import engine.achievements.MSelectionHighlighter;
   import engine.ads.AdMobManager;
   import engine.ads.InAppPurc;
   import engine.sound.Sounder;
   import engine.system.MLocale;
   import engine.system.Settings;
   import engine.system.stepTo;
   import flash.geom.Point;
   import gameObjects.Acceptor;
   import gameObjects.Background;
   import gameObjects.DescriptionFrame;
   import gameObjects.Gun;
   import gameObjects.Module;
   import gameObjects.Resource;
   import gameObjects.Ship;
   import gameObjects.ShipWave;
   import gameObjects.ShopItem;
   
   public class Hangar extends MScene
   {
      
      public static var needShowEffect:Boolean;
      
      public static var currentScene:Hangar;
      
      public static var currentHangar:Hangar;
      
      public static var overedModule:Module;
      
      public static var dragModule:Module;
      
      public static var gettedFromAcceptor:Acceptor;
      
      public static var needInit:Boolean = true;
      
      public static var portSize:int = 13;
      
      public static var enginersCount:int = 10;
      
      private static var needAdShow:Boolean = false;
      
      private static var launchAfterShowEnd:Boolean;
      
      private static var showInProcess:Boolean;
      
      private static var _gold:int;
      
      private static var dragXBegin:Number;
      
      private static var dragYBegin:Number;
      
      private static var isShortTouch:Boolean;
      
      private static var describedModule:Module;
      
      private static var moduleFromBox:Module;
      
      private static var boxAdded:Boolean = false;
      
      private static var needCheckBoxes:Boolean = true;
      
      private static var time:int;
      
      public static var DISABLE_DRAGGING:Boolean;
      
      public static var aliveAcceptors:Array = [];
      
      private static var p:Array = new Array(new Array(44,42,40,38,37,39,41,43,45),new Array(35,28,26,24,22,23,25,27,36),new Array(33,20,14,8,3,9,15,21,34),new Array(31,18,12,6,2,7,13,19,32),new Array(29,16,10,4,1,5,11,17,30));
      
      public var restoreBtn:MButton;
      
      public var dragHelp:MMovieClip;
      
      public var launchHelp:MMovieClip;
      
      public var mapBtn:MButton;
      
      public var shopAlert:MMovieClip;
      
      public var pilotsIcon:MMovieClip;
      
      public var labBtn:MMovieClip;
      
      public var circle:MDisplayObjectContainer;
      
      public var defaultAcceptor:Acceptor;
      
      private var circleNeed:Boolean;
      
      public var trashText:MTextField;
      
      public var trash:Acceptor;
      
      public var modulesLayer:MDisplayObjectContainer;
      
      public var portLayer:MDisplayObjectContainer;
      
      public var highlight:MSprite;
      
      public var selection:MSelectionHighlighter;
      
      public var shipContainer:MMovieClip;
      
      public var ship:Ship;
      
      public var bg:Background;
      
      public var descFrame:DescriptionFrame;
      
      public var shopLayer:MScrollLayer;
      
      private var shipDefaultY:Number = NaN;
      
      public var needReloadStore:Boolean;
      
      private var currentPortSize:int = -1;
      
      public var planetName:MTextField;
      
      public var capacityCounter:MTextField;
      
      public var fuelCounter:MTextField;
      
      public var controlCounter:MTextField;
      
      public var crystallsCounter:MTextField;
      
      private var lastAddedPortCellNum:int;
      
      private var lastAddedPortCell:Acceptor;
      
      public function Hangar()
      {
         super();
      }
      
      private static function itemsRestored() : void
      {
      }
      
      public static function restorePurchasesClick() : void
      {
         InAppPurc.restorePurchases(itemsRestored);
      }
      
      public static function getUnlockedModules() : Array
      {
         var _loc3_:String = Settings.read("UNLOCKEDMODULES");
         if(!_loc3_)
         {
            return [];
         }
         var _loc2_:Array = _loc3_.split(",");
         var _loc1_:Array = [];
         while(_loc2_.length > 0)
         {
            _loc1_.push(new Point(parseInt(_loc2_.pop()),parseInt(_loc2_.pop())));
         }
         return _loc1_;
      }
      
      public static function alreadyUnlocked(param1:int, param2:int) : Boolean
      {
         var _loc4_:Array = getUnlockedModules();
         for each(var _loc3_:Point in _loc4_)
         {
            if(_loc3_.x == param1)
            {
               if(_loc3_.y >= param2)
               {
                  return true;
               }
            }
         }
         return false;
      }
      
      public static function addContainer(param1:int = -1) : void
      {
         if(param1 == -1)
         {
            param1 = GameplayScene.getCurrentLevelNum() / 3 + 1;
         }
         needCheckBoxes = true;
         var _loc2_:Array = Settings.read("CONTAINERS");
         if(!_loc2_)
         {
            _loc2_ = [];
         }
         _loc2_.push(param1);
         Settings.write("CONTAINERS",_loc2_);
      }
      
      public static function markPremiumModuleAsHave(param1:int, param2:int) : void
      {
         Settings.write("HAS_" + param1 + "_" + param2,true);
      }
      
      public static function playerHaveThisPremiumModule(param1:int, param2:int) : Boolean
      {
         return Settings.read("HAS_" + param1 + "_" + param2,false);
      }
      
      public static function unlockModule(param1:int, param2:int, param3:Boolean = false) : void
      {
         var _loc7_:Array = null;
         var _loc5_:Array = null;
         if(param3)
         {
            if(InAppPurc.isPurchased(Module.getInapIdByTypeAndLevl(param1,param2)))
            {
               if(!playerHaveThisPremiumModule(param1,param2))
               {
                  markPremiumModuleAsHave(param1,param2);
                  currentHangar.attachModule(Module.getNew(param1,param2,0,0));
               }
               return;
            }
         }
         var _loc6_:Boolean = false;
         if(!alreadyUnlocked(param1,param2))
         {
            _loc7_ = getUnlockedModules();
            if(param1 != 36)
            {
               for each(var _loc4_:Point in _loc7_)
               {
                  if(_loc4_.x == param1)
                  {
                     if(_loc4_.y < param2 - 1)
                     {
                        _loc6_ = true;
                        _loc4_.y = param2;
                     }
                  }
               }
            }
            if(!_loc6_)
            {
               _loc7_.push(new Point(param1,param2));
            }
            _loc7_.sortOn(["y","x"],16);
            _loc5_ = [];
            for each(_loc4_ in _loc7_)
            {
               _loc5_.push(_loc4_.y);
               _loc5_.push(_loc4_.x);
            }
            Settings.write("UNLOCKEDMODULES",_loc5_.join(","));
         }
      }
      
      private static function enumAcceptors(param1:Array) : void
      {
         var _loc2_:Acceptor = null;
         for each(var _loc3_:MDisplayObject in param1)
         {
            _loc2_ = _loc3_ as Acceptor;
            if(_loc2_)
            {
               aliveAcceptors.push(_loc2_);
            }
         }
      }
      
      public static function addCrystals() : void
      {
         crystals += 100;
         currentScene.refreshCounters();
      }
      
      public static function save() : void
      {
         Settings.write("triesCounter",GameplayScene.triesCounter);
         Settings.write("score",GameplayScene.score);
         var _temp_1:* = Settings;
         var _loc1_:GameplayScene = GameplayScene;
         _temp_1.write("crystalsR",gameObjects.scenes.GameplayScene._ccR / -3 - 9);
         var _temp_2:* = Settings;
         var _loc2_:GameplayScene = GameplayScene;
         _temp_2.write("crystalsG",gameObjects.scenes.GameplayScene._ccG / -5 - 9);
         var _temp_3:* = Settings;
         var _loc3_:GameplayScene = GameplayScene;
         _temp_3.write("crystalsB",gameObjects.scenes.GameplayScene._ccB / -5 - 9);
         Settings.write("crystals",_gold);
         Settings.write("portSize",portSize);
         Settings.write("ingenersCount",enginersCount);
         Settings.write("currentLevelX",GameplayScene.currentLevelX);
         Settings.write("currentLevelY",GameplayScene.currentLevelY);
         Settings.write("completedLevelX",GameplayScene.completedLevelX);
         Settings.write("completedLevelY",GameplayScene.completedLevelY);
         Settings.write("maxCompletedLevelNum",GameplayScene.maxCompletedLevelNum);
      }
      
      public static function load() : void
      {
         _gold = Settings.read("crystals",-21);
         GameplayScene.triesCounter = Settings.read("triesCounter",0);
         GameplayScene.score = Settings.read("score",0);
         var _temp_2:* = GameplayScene;
         var _loc4_:* = Settings.read("crystalsR",1);
         var _loc1_:GameplayScene = _temp_2;
         gameObjects.scenes.GameplayScene._ccR = (_loc4_ + 9) * -3;
         var _temp_4:* = GameplayScene;
         var _loc5_:* = Settings.read("crystalsG",1);
         var _loc2_:GameplayScene = _temp_4;
         gameObjects.scenes.GameplayScene._ccG = (_loc5_ + 9) * -5;
         var _temp_6:* = GameplayScene;
         var _loc6_:* = Settings.read("crystalsB",1);
         var _loc3_:GameplayScene = _temp_6;
         gameObjects.scenes.GameplayScene._ccB = (_loc6_ + 9) * -5;
         portSize = Settings.read("portSize",13);
         enginersCount = Settings.read("ingenersCount",3);
         GameplayScene.currentLevelX = Settings.read("currentLevelX",0);
         GameplayScene.currentLevelY = Settings.read("currentLevelY",0);
         GameplayScene.completedLevelX = Settings.read("completedLevelX",-1);
         GameplayScene.completedLevelY = Settings.read("completedLevelY",0);
         GameplayScene.maxCompletedLevelNum = Settings.read("maxCompletedLevelNum",0);
         GameplayScene.recalcMaxCompletedLeve();
      }
      
      public static function addEnginer() : void
      {
         Hangar.currentHangar.labBtn.visible = true;
         Hangar.currentHangar.labBtn.play();
         Hangar.enginersCount++;
      }
      
      private static function labIsVisible() : Boolean
      {
         return enginersCount > 3;
      }
      
      public static function addCrystalR() : void
      {
         GameplayScene.crystalsR++;
      }
      
      public static function addCrystalG() : void
      {
         GameplayScene.crystalsG++;
      }
      
      public static function addCrystalB() : void
      {
         GameplayScene.crystalsB++;
      }
      
      public static function showEnded() : void
      {
         showInProcess = false;
         if(launchAfterShowEnd)
         {
            launchAfterShowEnd = false;
            currentHangar.go();
         }
      }
      
      public static function reset() : void
      {
         needShowEffect = false;
         var _loc1_:int = 0;
         gameObjects.scenes.Hangar._gold = (_loc1_ + 7) * -3;
         boxAdded = false;
         needCheckBoxes = true;
         if(currentHangar)
         {
            while(currentHangar.ship.modules.childrens.length > 0)
            {
               (currentHangar.ship.modules.childrens[0] as Module).remove();
            }
            while(currentHangar.modulesLayer.childrens.length > 0)
            {
               (currentHangar.modulesLayer.childrens[0] as Module).remove();
            }
            currentHangar.ship.reset();
         }
      }
      
      public static function get crystals() : int
      {
         return _gold / -3 - 7;
      }
      
      public static function set crystals(param1:int) : void
      {
         _gold = (param1 + 7) * -3;
      }
      
      public static function increasePort() : void
      {
         if(portSize < 45)
         {
            portSize = portSize + 1;
            if(portSize >= 45)
            {
               AchievementButton.giveIt("BUILD45");
            }
            currentHangar.renewPort();
            currentHangar.pilotsIcon.play();
            save();
            currentHangar.refreshCounters();
         }
      }
      
      public static function showVideoDialogue() : void
      {
         MStage.makeItModal(Lib.loadObject("videoDialogue") as MDisplayObjectContainer);
      }
      
      public static function showRevardedVideo() : void
      {
         AdMobManager.showRewardedAd(reverdedVideoShowed);
      }
      
      private static function reverdedVideoShowed() : void
      {
         var _loc2_:int = 0;
         var _loc3_:Module = null;
         MStage.hideQuestion();
         Module.aliensVideoEnforced = true;
         var _loc1_:Array = MStage.currentScene.findChildren(Module);
         _loc2_ = 0;
         while(_loc2_ < _loc1_.length)
         {
            _loc3_ = _loc1_[_loc2_];
            if(_loc3_.isVideoEnforced() && _loc3_.upgradeBtn)
            {
               _loc3_.upgradeBtn.remove();
               _loc3_.upgradeBtn = null;
            }
            _loc2_++;
         }
         _loc3_ = describedModule;
         currentScene.descModule(null);
         currentScene.descModule(_loc3_);
         FlyText.flyText(MLocale.g("alien_enforced"),820 / 2,480 / 2);
      }
      
      public static function openBox() : void
      {
         MButton.clickedButton.enabled = false;
         var _loc2_:MMovieClip = MButton.clickedButton.parent as MMovieClip;
         _loc2_.stop();
         _loc2_.r = 0;
         moduleFromBox = (MButton.clickedButton.getChildrenByName("m") as MDisplayObjectContainer).getChildrenByName("m") as Module;
         GameplayScene.spawnStar(_loc2_.x_Global,_loc2_.y_Global,7);
         moduleFromBox.level = getBoxType();
         var _loc1_:Array = MButton.clickedButton.childrens;
         for each(_loc2_ in _loc1_)
         {
            _loc2_.play();
         }
      }
      
      public static function openCollectedItemBtn() : void
      {
         moduleFromBox = null;
         (MButton.clickedButton.parent as MMovieClip).play();
         var _loc1_:MMovieClip = MButton.clickedButton.parent.parent as MMovieClip;
         _loc1_.stop();
         _loc1_.r = 0;
         MStage.makeItModal(Lib.loadObject(MButton.clickedButton.name));
      }
      
      private static function getBoxType(param1:Boolean = false) : int
      {
         var _loc2_:int = 0;
         var _loc3_:Array = Settings.read("CONTAINERS");
         if(_loc3_)
         {
            _loc2_ = int(_loc3_[0]);
            if(param1)
            {
               _loc3_.shift();
               if(_loc3_.length <= 0)
               {
                  _loc3_ = null;
               }
               Settings.write("CONTAINERS",_loc3_);
            }
            return _loc2_;
         }
         return 0;
      }
      
      public static function boxAnimEnded() : void
      {
         var _loc1_:Module = null;
         if(moduleFromBox)
         {
            _loc1_ = Module.getNew(moduleFromBox.type,moduleFromBox.level,0,0);
            currentScene.attachModule(_loc1_);
            currentScene.defaultAcceptor.realignAll();
            _loc1_.x = moduleFromBox.x_Global;
            _loc1_.y = moduleFromBox.y_Global;
            _loc1_.xSpeed = -40;
            _loc1_.ySpeed = 20;
         }
         getBoxType(true);
         currentScene.getChildrenByName("contBtn").remove();
         boxAdded = false;
         needCheckBoxes = true;
         save();
      }
      
      private function onShowShop() : void
      {
         bg.seed(211212);
         ShopItem.resetShop(getUnlockedModules());
         aliveAcceptors.length = 0;
         enumAcceptors(childrens);
      }
      
      private function initModules() : void
      {
         unlockModule(5,1);
         unlockModule(10,1);
         unlockModule(15,1);
         unlockModule(25,1);
         unlockPremiumModules();
         attachModule(Module.getNew(10,1,0,0));
         attachModule(Module.getNew(25,1,0,0));
         attachModule(Module.getNew(0,1,portLayer.x,portLayer.y + 50));
         attachModule(Module.getNew(25,1,portLayer.x,portLayer.y + 100));
         attachModule(Module.getNew(5,1,portLayer.x,portLayer.y + 150));
      }
      
      override public function onHide() : void
      {
         if(!DISABLE_DRAGGING)
         {
            if(!isShop())
            {
               if(ship)
               {
                  ship.save(getShipModules());
               }
            }
            saveHangar();
         }
         if(isShop())
         {
            currentHangar.needReloadStore = true;
            ShopItem.hideNewHelpAll();
         }
      }
      
      private function saveHangar() : void
      {
         currentScene.onMouseUp(0,0);
         currentScene.defaultAcceptor.save("playerStore");
         save();
      }
      
      override public function constructor() : void
      {
         currentPortSize = -1;
         needReloadStore = true;
      }
      
      override public function onShow() : void
      {
         var _loc1_:Array = null;
         if(needAdShow)
         {
            Module.aliensVideoEnforced = false;
            needAdShow = false;
            AdMobManager.showFulscreenAd(0,6,3);
         }
         dragModule = null;
         Resource.clear();
         Unit.clear();
         Galaxy.recreateFriendsColors();
         DISABLE_DRAGGING = false;
         if(!isShop())
         {
            currentHangar = this;
         }
         else
         {
            needReloadStore = true;
         }
         currentScene = this;
         Module.ship = null;
         Module.dragTime = true;
         Gun.lockAll = true;
         if(!isShop())
         {
            onShowHangar();
         }
         else
         {
            onShowShop();
         }
         refreshCounters();
         launchAfterShowEnd = false;
         showInProcess = false;
         if(!isShop())
         {
            if(!GameplayScene.levelIsCompleted(GameplayScene.currentLevelX,GameplayScene.currentLevelY) && needShowEffect)
            {
               showInProcess = true;
               for each(var _loc2_:MSprite in ship.links.childrens)
               {
                  _loc2_.alpha = 0;
               }
               _loc1_ = getShipModules();
               for each(_loc2_ in _loc1_)
               {
                  _loc2_.alpha = 0;
               }
               ShipWave.spawnWave("eff_showWave");
            }
         }
         if(needReloadStore)
         {
            defaultAcceptor.load("playerStore",modulesLayer);
            for each(var _loc3_:Module in defaultAcceptor.modules)
            {
               modulesLayer.addChild(_loc3_);
            }
         }
         descModule(null);
         defaultAcceptor.realignAll();
         for each(_loc3_ in Module.all)
         {
            _loc3_.x = _loc3_.toX;
            _loc3_.y = _loc3_.toY;
         }
         needShowEffect = false;
         if(GameplayScene.levelIsCompleted(GameplayScene.currentLevelX,GameplayScene.currentLevelY))
         {
            if(GameplayScene.getCurrentLevelNum() >= 127)
            {
               MStage.showItSceneNow("winroom");
            }
            else
            {
               MStage.showItSceneNow("mapScene");
            }
         }
      }
      
      private function isShop() : Boolean
      {
         return !portLayer;
      }
      
      public function refreshCounters() : void
      {
         var _loc1_:Array = null;
         if(!isShop())
         {
            _loc1_ = getShipModules();
            ship.rebuildLinks(_loc1_);
            ship.reclacStats(_loc1_);
            controlCounter.setText(_loc1_.length + "/" + portSize);
            fuelCounter.setText(ship.TOTAL_FUEL.toString());
            capacityCounter.setText(ship.TOTAL_CAPACITY.toString());
            ship.sortModulesByGunLen(modulesLayer.childrens);
         }
         crystallsCounter.setText((gameObjects.scenes.Hangar._gold / -3 - 7).toString());
      }
      
      public function attachModule(param1:Module) : void
      {
         modulesLayer.addChild(param1);
         var _loc2_:Acceptor = getAcceptorUnderModule(param1);
         if(_loc2_)
         {
            _loc2_.accept(param1,true);
         }
         else
         {
            defaultAcceptor.accept(param1,true);
         }
      }
      
      override public function onMouseDown(param1:Number, param2:Number) : void
      {
         isShortTouch = true;
         dragXBegin = param1;
         dragYBegin = param2;
         if(dragModule)
         {
            return;
         }
         dragModule = getModuleUnderMouse();
         descModule(dragModule);
         if(dragModule)
         {
            Sounder.snd(21);
            gettedFromAcceptor = dragModule.acceptor;
            if(dragModule.acceptor)
            {
               dragModule.acceptor.detach(dragModule);
            }
            refreshCounters();
            modulesLayer.addChild(dragModule);
            dragModule.toX = param1;
            dragModule.toY = param2;
         }
      }
      
      public function descModule(param1:Module) : void
      {
         var _loc2_:int = 0;
         if(describedModule != param1)
         {
            if(param1)
            {
               circleNeed = param1.range > 0;
               circle.alpha = 0;
               if(circleNeed)
               {
                  circle.scale = param1.range / 125;
               }
               _loc2_ = 72;
               if(param1.damage > 0)
               {
                  _loc2_ = 73;
               }
               else if(param1.capacity > 0)
               {
                  _loc2_ = 74;
               }
               for each(var _loc3_:MSprite in (circle.childrens[0] as MDisplayObjectContainer).childrens)
               {
                  _loc3_.animation = _loc2_;
               }
               descFrame.show(param1.getTitle(),param1.getDescText());
               if(trashText)
               {
                  if(param1.isPremium)
                  {
                     trash.visible = false;
                     trashText.visible = false;
                  }
                  else
                  {
                     trash.visible = true;
                     trashText.visible = true;
                     trashText.setText(MLocale.g("TRASH2").replace("%",(int(param1.price / 2 + 0.6)).toString()));
                  }
               }
            }
            else
            {
               if(trashText)
               {
                  trash.visible = true;
                  trashText.visible = true;
                  trashText.setText(MLocale.g("TRASH"));
               }
               descFrame.hide();
            }
            describedModule = param1;
            selection.select(param1);
         }
      }
      
      private function getModuleUnderMouse() : Module
      {
         var _loc2_:Number = NaN;
         if(DISABLE_DRAGGING)
         {
            return null;
         }
         var _loc1_:Module = null;
         var _loc3_:Number = 100000000;
         var _loc4_:Number = MEngine.mouseX;
         var _loc5_:Number = MEngine.mouseY;
         for each(var _loc6_:Module in modulesLayer.childrens)
         {
            if(_loc6_.alpha > 0.9)
            {
               if(Math.abs(_loc6_.x_Global - _loc4_) < 25 && Math.abs(_loc6_.y_Global - _loc5_) < 25)
               {
                  _loc2_ = (_loc6_.x_Global - _loc4_) * (_loc6_.x_Global - _loc4_) + (_loc6_.y_Global - _loc5_) * (_loc6_.y_Global - _loc5_);
                  if(_loc3_ > _loc2_)
                  {
                     _loc1_ = _loc6_;
                     _loc3_ = _loc2_;
                  }
               }
            }
         }
         return _loc1_;
      }
      
      private function getAcceptorUnderModule(param1:Module) : Acceptor
      {
         if(DISABLE_DRAGGING)
         {
            return null;
         }
         for each(var _loc2_:Acceptor in aliveAcceptors)
         {
            if(param1.toX >= _loc2_.x_Global + _loc2_.rect.left)
            {
               if(param1.toX <= _loc2_.x_Global + _loc2_.rect.right)
               {
                  if(param1.toY >= _loc2_.y_Global + _loc2_.rect.top)
                  {
                     if(param1.toY <= _loc2_.y_Global + _loc2_.rect.bottom)
                     {
                        return _loc2_;
                     }
                  }
               }
            }
         }
         return null;
      }
      
      override public function onMouseUp(param1:Number, param2:Number) : void
      {
         var _loc5_:Array = null;
         var _loc3_:Acceptor = null;
         var _loc6_:int = 0;
         var _loc4_:Module = null;
         if(dragModule)
         {
            if(isShortTouch && nameInLib === "hangar" && dragModule.canVideoEnforced() && !dragModule.isVideoEnforced())
            {
               showVideoDialogue();
            }
            _loc5_ = getShipModules();
            _loc3_ = getAcceptorUnderModule(dragModule);
            if(_loc3_)
            {
               if(_loc3_.canAccept(dragModule))
               {
                  if(_loc3_.isSingle)
                  {
                     _loc5_.push(dragModule);
                     if(_loc3_.currentModule)
                     {
                        if(!gettedFromAcceptor.isSingle)
                        {
                           _loc6_ = _loc5_.indexOf(_loc3_.currentModule);
                           _loc5_.splice(_loc6_,1);
                        }
                     }
                  }
                  if(shipIsWrong(_loc5_))
                  {
                     Sounder.snd(20);
                     return;
                  }
                  if(_loc3_.isSingle)
                  {
                     Sounder.snd(19);
                  }
                  if(_loc3_.isSingle && _loc3_.currentModule)
                  {
                     _loc4_ = _loc3_.currentModule;
                     _loc3_.detach(_loc4_);
                     if(gettedFromAcceptor)
                     {
                        gettedFromAcceptor.accept(_loc4_);
                     }
                     else
                     {
                        defaultAcceptor.accept(_loc4_);
                     }
                  }
                  _loc3_.accept(dragModule);
               }
               else if(dragModule.acceptor)
               {
                  dragModule.acceptor.accept(dragModule);
               }
               else
               {
                  defaultAcceptor.accept(dragModule);
               }
            }
            else
            {
               if(shipIsWrong(_loc5_))
               {
                  return;
               }
               defaultAcceptor.accept(dragModule);
            }
            onDragEnd();
         }
      }
      
      private function onDragEnd() : void
      {
         dragModule = null;
         refreshCounters();
      }
      
      private function shipIsWrong(param1:Array) : Boolean
      {
         if(isShop())
         {
            return false;
         }
         ship.reclacStats(param1);
         if(ship.TOTAL_CAPACITY <= 0 || ship.TOTAL_CABINS <= 0 || ship.TOTAL_FUEL <= 0)
         {
            gettedFromAcceptor.accept(dragModule);
            onDragEnd();
            return true;
         }
         return false;
      }
      
      private function onShowHangar() : void
      {
         var _loc1_:Array = null;
         var _loc2_:Module = null;
         Galaxy.generateName(GameplayScene.xyToSeed(GameplayScene.currentLevelX,GameplayScene.currentLevelY));
         var _loc3_:String = Galaxy.name;
         if(GameplayScene.getCurrentLevelNum() > 0)
         {
            _loc3_ += " (" + GameplayScene.getCurrentLevelNum() + ")";
         }
         planetName.setText(_loc3_);
         bg.seed(12);
         renewPort();
         labBtn.visible = labIsVisible();
         labBtn.isPlaying = false;
         if(labBtn.visible)
         {
            labBtn.alpha = 1;
         }
         if(isNaN(shipDefaultY))
         {
            shipDefaultY = shipContainer.y;
         }
         ship = shipContainer.getChildrenByName("ship") as Ship;
         ship.x = 0;
         ship.y = 0;
         shipContainer.stop();
         shipContainer.resetTimeLine();
         shipContainer.y = shipDefaultY;
         shipContainer.recalcGlobals();
         ship.recalcGlobals();
         shopAlert.visible = ShopItem.alertNeed(getUnlockedModules());
         if(ship.modules.childrens.length == 0 && getShipModules().length == 0)
         {
            _loc1_ = ship.loadModules();
            if(_loc1_.length > 0)
            {
               while(_loc1_.length > 0)
               {
                  _loc2_ = _loc1_.pop();
                  _loc2_.x += ship.x_Global;
                  _loc2_.y += ship.y_Global;
                  _loc2_.toX = _loc2_.x;
                  _loc2_.toY = _loc2_.y;
                  attachModule(_loc2_);
               }
            }
            else
            {
               needReloadStore = false;
               initModules();
            }
         }
         else
         {
            while(ship.modules.childrens.length > 0)
            {
               _loc2_ = ship.modules.getChildrenAt(0) as Module;
               _loc2_.toX += ship.x_Global;
               _loc2_.toY += ship.y_Global;
               _loc2_.x = _loc2_.toX;
               _loc2_.y = _loc2_.toY;
               attachModule(_loc2_);
            }
         }
      }
      
      private function cellIsUnlocked(param1:int, param2:int) : Boolean
      {
         return p[4 - param2][4 + param1] <= portSize;
      }
      
      private function renewPort() : void
      {
         var _loc7_:Array = null;
         var _loc2_:MDisplayObject = null;
         var _loc1_:Acceptor = null;
         var _loc4_:int = 0;
         var _loc5_:int = 0;
         var _loc3_:MSprite = null;
         var _loc6_:int = 0;
         if(portSize != currentPortSize)
         {
            _loc7_ = getShipModules();
            while(portLayer.childrens.length > 0)
            {
               _loc2_ = portLayer.childrens[0] as MDisplayObject;
               if(_loc2_ is Acceptor)
               {
                  _loc1_ = _loc2_ as Acceptor;
                  if(_loc1_.currentModule)
                  {
                     _loc1_.detach(_loc1_.currentModule);
                  }
               }
               _loc2_.remove();
            }
            lastAddedPortCellNum = 0;
            _loc4_ = -4;
            while(_loc4_ <= 4)
            {
               _loc5_ = 0;
               while(_loc5_ <= 4)
               {
                  if(cellIsUnlocked(_loc4_,_loc5_))
                  {
                     _loc3_ = Lib.loadObject("port_a") as Acceptor;
                     _loc6_ = int(p[4 - _loc5_][4 + _loc4_]);
                     if(lastAddedPortCellNum < _loc6_)
                     {
                        lastAddedPortCellNum = _loc6_;
                        lastAddedPortCell = _loc3_ as Acceptor;
                     }
                  }
                  else
                  {
                     _loc3_ = Lib.loadObject("port_l") as MSprite;
                  }
                  _loc3_.x = _loc4_ * 50;
                  _loc3_.y = _loc5_ * -50 + 150;
                  portLayer.addChild(_loc3_);
                  _loc3_.recalcGlobals();
                  _loc5_++;
               }
               _loc4_++;
            }
            enumHangarAcceptors();
            for each(var _loc8_:Module in _loc7_)
            {
               _loc1_ = getAcceptorUnderModule(_loc8_);
               _loc1_.accept(_loc8_);
            }
            currentPortSize = portSize;
         }
         else
         {
            enumHangarAcceptors();
         }
      }
      
      private function enumHangarAcceptors() : void
      {
         aliveAcceptors.length = 0;
         enumAcceptors(childrens);
         enumAcceptors(portLayer.childrens);
      }
      
      override public function onMouseMove(param1:Number, param2:Number) : void
      {
         var _loc3_:Number = dragXBegin - param1;
         var _loc4_:Number = dragYBegin - param2;
         if(_loc3_ * _loc3_ + _loc4_ * _loc4_ > 625)
         {
            isShortTouch = false;
         }
         if(dragModule)
         {
            dragModule.toX = param1;
            dragModule.toY = param2;
         }
         else
         {
            overedModule = getModuleUnderMouse();
         }
      }
      
      private function unlockPremiumModules() : void
      {
         unlockModule(36,1,true);
         unlockModule(36,3,true);
         unlockModule(36,5,true);
         unlockModule(36,10,true);
         unlockModule(1,5,true);
         unlockModule(2,5,true);
         unlockModule(3,5,true);
      }
      
      override public function update() : void
      {
         var _loc2_:int = 0;
         var _loc1_:Acceptor = null;
         time = time + 1;
         if(dragHelp)
         {
            if(defaultAcceptor.modules.length == 0 && dragModule == null || gameObjects.scenes.Hangar._gold / -3 - 7 > 0 || GameplayScene.currentLevelX != 0 || GameplayScene.currentLevelY != 0)
            {
               dragHelp.remove();
               dragHelp = null;
            }
         }
         if(launchHelp)
         {
            if(DISABLE_DRAGGING || gameObjects.scenes.Hangar._gold / -3 - 7 > 0 || GameplayScene.currentLevelX != 0 || GameplayScene.currentLevelY != 0)
            {
               launchHelp.remove();
               launchHelp = null;
            }
            else
            {
               launchHelp.visible = dragHelp == null;
            }
         }
         if(pilotsIcon)
         {
            controlCounter.visible = pilotsIcon.visible;
            if(lastAddedPortCell)
            {
               lastAddedPortCell.visible = pilotsIcon.visible;
            }
         }
         if(needCheckBoxes && !isShop())
         {
            if(!boxAdded)
            {
               if((time & 0x3F) == 5)
               {
                  _loc2_ = getBoxType();
                  if(_loc2_ != 0)
                  {
                     switch(_loc2_ - -30)
                     {
                        case 0:
                           addChild(Lib.loadObject("enginer_btn"));
                           break;
                        case 10:
                           addChild(Lib.loadObject("aust_btn"));
                           break;
                        default:
                           addChild(Lib.loadObject("contBtn"));
                     }
                     boxAdded = true;
                  }
                  else
                  {
                     needCheckBoxes = false;
                  }
               }
            }
         }
         if(describedModule)
         {
            circle.x = describedModule.x_Global + describedModule.xSpeed;
            circle.y = describedModule.y_Global + describedModule.ySpeed;
            if(circleNeed)
            {
               circle.visible = true;
               circle.alpha = stepTo(circle.alpha,0.5,0.025);
            }
         }
         else if(circle.alpha > 0)
         {
            circle.alpha -= 0.025;
            if(circle.alpha <= 0)
            {
               circle.visible = false;
            }
         }
         if(dragModule)
         {
            MStage.scrollX = 0;
            MStage.scrollY = 0;
            _loc1_ = getAcceptorUnderModule(dragModule);
            if(_loc1_)
            {
               _loc1_.align(dragModule);
            }
         }
         if(overedModule && !dragModule)
         {
            highlight.visible = true;
            highlight.x = overedModule.x;
            highlight.y = overedModule.y;
         }
         else
         {
            highlight.visible = false;
         }
         MStage.cursorPointer ||= overedModule != null || dragModule != null;
      }
      
      public function getShipModules() : Array
      {
         var _loc2_:Array = [];
         for each(var _loc1_:Acceptor in aliveAcceptors)
         {
            if(_loc1_.isSingle && _loc1_.currentModule)
            {
               _loc2_.push(_loc1_.currentModule);
            }
         }
         return _loc2_;
      }
      
      public function go() : void
      {
         var _loc2_:Acceptor = null;
         needAdShow = true;
         if(shipContainer.isPlaying)
         {
            return;
         }
         if(showInProcess)
         {
            launchAfterShowEnd = true;
            return;
         }
         GameplayScene.triesCounter++;
         Sounder.snd(42);
         var _loc1_:Array = getShipModules();
         ship.save(_loc1_);
         saveHangar();
         for each(var _loc3_:Module in _loc1_)
         {
            _loc2_ = getAcceptorUnderModule(_loc3_);
            _loc2_.detach(_loc3_);
            _loc3_.toX -= ship.x_Global;
            _loc3_.x = _loc3_.toX;
            _loc3_.toY -= ship.y_Global;
            _loc3_.y = _loc3_.toY;
            ship.modules.addChild(_loc3_);
         }
         ship.sortModulesByGunLen(ship.modules.childrens);
         DISABLE_DRAGGING = true;
         ship.enableEngines();
         shipContainer.play();
      }
   }
}

