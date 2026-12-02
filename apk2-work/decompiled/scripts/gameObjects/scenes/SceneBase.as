package gameObjects.scenes
{
   import engine.FlyText;
   import engine.Lib;
   import engine.MButton;
   import engine.MDisplayObjectContainer;
   import engine.MEngine;
   import engine.MFillSprite;
   import engine.MScene;
   import engine.MSprite;
   import engine.MStage;
   import engine.MTextField;
   import engine.MTileGrid;
   import engine.achievements.AchievementButton;
   import engine.achievements.MSelectionHighlighter;
   import engine.ads.AdMobManager;
   import engine.sound.Sounder;
   import engine.system.MLocale;
   import gameObjects.Cabin;
   import gameObjects.Module;
   import gameObjects.Shield;
   import gameObjects.Ship;
   import gameObjects.ShopItem;
   import gameObjects.Soplo;
   import gameObjects.Taker;
   
   public class SceneBase extends MScene
   {
      
      public static var playerShip:Ship;
      
      public static var currentScene:SceneBase;
      
      private static var _overedModule:Module;
      
      public static var dragModule:Module;
      
      public static var needReset:Boolean;
      
      public static var instance:SceneBase;
      
      private static var isClick:Boolean;
      
      private static var downMouseX:Number;
      
      private static var downMouseY:Number;
      
      public static var startDragShipX:int;
      
      public static var startDragShipY:int;
      
      public static var aliveModulesForDrag:Array = [];
      
      public static var tp:TileGridProcessor = new TileGridProcessor();
      
      private static var descs:Array = [];
      
      public var storedModulesOnly:Boolean;
      
      public var circle:MDisplayObjectContainer;
      
      public var dragLayer:MDisplayObjectContainer;
      
      public var portrait:MSprite;
      
      public var noice:MFillSprite;
      
      public var ship:Ship;
      
      public var fuelCounter:MTextField;
      
      public var capacityCounter:MTextField;
      
      public var shieldCounter:MTextField;
      
      public var storage:MSprite;
      
      public var port:MTileGrid;
      
      public var descSpec:MTextField;
      
      public var descT:MTextField;
      
      public var desc1:MTextField;
      
      public var desc2:MTextField;
      
      public var desc3:MTextField;
      
      public var desc4:MTextField;
      
      public var ironCounter:MTextField;
      
      public var starsCounter:MTextField;
      
      public var selection:MSelectionHighlighter;
      
      private var launchCounter:int = 0;
      
      private var noicePhase:Number = 0;
      
      private var describedModule:Module;
      
      private var curDescID:int;
      
      public function SceneBase()
      {
         super();
      }
      
      private static function get overedModule() : Module
      {
         return _overedModule;
      }
      
      private static function set overedModule(param1:Module) : void
      {
         if(_overedModule != param1)
         {
            if(_overedModule)
            {
               _overedModule.r = 0;
               _overedModule = null;
            }
            if(param1)
            {
               _overedModule = param1;
               param1.r = 0.12;
            }
         }
      }
      
      public static function reset() : void
      {
         needReset = true;
         MapScene.instance = null;
         Shop.inst = null;
         MapScene.initMap();
         Shop.initShop();
      }
      
      private static function _reset() : void
      {
         try
         {
            Hangar.instance.disposeAllStoredModules(true);
         }
         catch(e:Error)
         {
         }
         Hangar.portSize = 1;
         Hangar.needElectro = false;
         Hangar.iron = 5;
         Hangar.stars = 5;
         Hangar.containersCount = 0;
         if(playerShip)
         {
            playerShip.removeAllModules(true);
            addModuleInitial("mod_cabin1",0,0);
            addModuleInitial("mod_taker1",0,50);
            addModuleInitial("mod_fuel1",0,100);
            addModuleInitial("mod_taker1");
            addModuleInitial("mod_gun1");
            addModuleInitial("mod_fuel1");
            playerShip.refreshDeco();
         }
      }
      
      public static function emailClick() : void
      {
         var _loc1_:String = (MButton.clickedButton.getChildrenByName("email") as MTextField).getText();
         MStage.openURL("mailto:" + _loc1_);
      }
      
      private static function deliveryAllModules() : void
      {
         for each(var _loc1_:Module in currentScene.storage.childrens)
         {
            _loc1_.x = _loc1_.toX;
            _loc1_.y = _loc1_.toY;
         }
      }
      
      public static function disposeModule(param1:Module) : void
      {
         if(param1.parent)
         {
            param1.remove();
         }
      }
      
      public static function addModuleInitial(param1:String, param2:Number = NaN, param3:Number = NaN, param4:Boolean = true) : Module
      {
         var _loc5_:Module = Lib.loadObject(param1) as Module;
         if(isNaN(param2))
         {
            currentScene.storeModule(_loc5_,false);
         }
         else if(currentScene is Hangar)
         {
            _loc5_.toX = _loc5_.x = param2 + playerShip.x;
            _loc5_.toY = _loc5_.y = param3 + playerShip.y;
            playerShip.addModule(_loc5_);
         }
         _loc5_.landing();
         currentScene.arangeStoredModules();
         if(param4)
         {
            deliveryAllModules();
         }
         return _loc5_;
      }
      
      public static function addIron() : void
      {
         MStage.showItSceneNow("premiumShop");
      }
      
      public static function addStars() : void
      {
         MStage.showItSceneNow("premiumShop");
      }
      
      public static function addResources(param1:int, param2:int) : void
      {
         Hangar.stars += param2;
         Hangar.iron += param1;
         currentScene.updateCounters();
         ShopItem.refreshAll();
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
         Module.upgradedByVide = true;
         var _loc1_:Array = MStage.currentScene.findChildren(Module);
         _loc2_ = 0;
         while(_loc2_ < _loc1_.length)
         {
            _loc3_ = _loc1_[_loc2_];
            _loc2_++;
         }
         _loc3_ = instance.describedModule;
         instance.describeModule(null,true);
         instance.describeModule(_loc3_);
         FlyText.flyText(MLocale.g("alien_enforced"),820 / 2,480 / 2);
      }
      
      override public function onShow() : void
      {
         instance = this;
         Shop.initShop();
         MapScene.initMap();
         GameplayScene.bgSetup();
         faderType = "";
         y = 0;
         Soplo.off = true;
         Module.dragTime = true;
         Module.gameTime = false;
         launchCounter = 0;
         currentScene = this;
         startDragShipX = -100000;
         noice.visible = false;
         if(descT)
         {
            describeModule(null,true);
            descs.length = 0;
            descs.push(desc1);
            descs.push(desc2);
            descs.push(desc3);
            descs.push(desc4);
         }
         if(selection)
         {
            selection.select();
         }
         if(ship)
         {
            playerShip = ship;
            ship.landing(port.x + 225,port.y + 125);
         }
         noicePhase = 0;
         if(needReset)
         {
            _reset();
            needReset = false;
            Shop.initShop();
         }
         else
         {
            loadStoredModules();
         }
         arangeStoredModules();
         updateCounters();
         refreshStats();
         deliveryAllModules();
      }
      
      override public function onHide() : void
      {
         overedModule = null;
         Hangar.save();
      }
      
      private function disposeAllStoredModules(param1:Boolean = false) : void
      {
         var _loc3_:Module = null;
         var _loc2_:int = 0;
         while(storage.childrens.length > _loc2_)
         {
            _loc3_ = storage.childrens[_loc2_];
            if(param1 && _loc3_.isPremium())
            {
               _loc2_++;
            }
            else
            {
               unstoreModule(_loc3_);
               disposeModule(_loc3_);
            }
         }
      }
      
      public function loadStoredModules() : void
      {
         disposeAllStoredModules();
         var _loc1_:Array = Hangar.loadModulesList("storedModules");
         for each(var _loc2_:Module in _loc1_)
         {
            storeModule(_loc2_);
            _loc2_.landing();
         }
      }
      
      public function saveStoredModules() : void
      {
         Hangar.saveModulesList("storedModules",storage.childrens);
      }
      
      override public function update() : void
      {
         var _loc1_:Array = null;
         aliveModulesForDrag.length = 0;
         MStage.cursorPointer ||= overedModule != null;
         if(circle)
         {
            if(describedModule && describedModule.range > 0)
            {
               circle.x = describedModule.x_Global;
               circle.y = describedModule.y_Global;
               if(circle.alpha < 1)
               {
                  circle.alpha += 0.05;
               }
               circle.scale = describedModule.range / 128;
               _loc1_ = (circle.childrens[0] as MDisplayObjectContainer).childrens;
               for each(var _loc2_:MSprite in _loc1_)
               {
                  if(describedModule is Taker)
                  {
                     _loc2_.animation = 256;
                  }
                  else if(describedModule is Shield)
                  {
                     _loc2_.animation = 258;
                  }
                  else
                  {
                     _loc2_.animation = 257;
                  }
               }
            }
            else if(circle.alpha >= 0)
            {
               circle.alpha -= 0.05;
            }
         }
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
         if(!Module.dragTime)
         {
            launchCounter = launchCounter + 1;
            ship.x += Math.random() * 2 - 1;
            if(launchCounter > 50)
            {
               ship.scale *= 1.001;
               ship.ySpeed -= 0.8;
               y += ship.ySpeed * -0.3;
               MStage.currentFader.y = -y + 240;
            }
         }
      }
      
      override public function onMouseDown(param1:Number, param2:Number) : void
      {
         if(!Module.dragTime)
         {
            return;
         }
         downMouseX = param1;
         downMouseY = param2;
         isClick = true;
         dragModule = getModuleUnderMouse();
         overedModule = null;
         if(dragModule)
         {
            Sounder.snd(35);
            if(!dragModule.ship)
            {
               if(dragModule.parent is ShopItem)
               {
                  selection.select(dragModule);
                  describeModule(dragModule);
                  dragModule = null;
                  return;
               }
               unstoreModule(dragModule);
               startDragShipX = -100000;
            }
            else
            {
               startDragShipX = dragModule.inX;
               startDragShipY = dragModule.inY;
               playerShip.removeModule(dragModule);
               SceneBase.currentScene.dragLayer.addChild(dragModule);
               playerShip.refreshDeco();
               refreshStats();
            }
            onMouseMove(param1,param2);
         }
         selection.select(dragModule);
         describeModule(dragModule);
         if(!dragModule)
         {
            if(cellAt(param1,param2) == 1)
            {
               portrait.visible = true;
               noicePhase = 1.5;
               desc1.setText(MLocale.g("LOCKHELP1"));
               desc3.setText(MLocale.g("LOCKHELP2"));
            }
            else if(cellAt(param1,param2) == 2)
            {
               portrait.visible = true;
               noicePhase = 1.5;
               desc1.setText(MLocale.g("PORTHELP1"));
               desc3.setText(MLocale.g("PORTHELP2"));
            }
         }
      }
      
      private function getModuleUnderMouse() : Module
      {
         var _loc2_:Number = NaN;
         var _loc1_:Module = null;
         var _loc3_:Number = 100000000;
         var _loc4_:Number = MEngine.mouseX;
         var _loc5_:Number = MEngine.mouseY;
         for each(var _loc6_:Module in aliveModulesForDrag)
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
         return _loc1_;
      }
      
      private function descField(param1:int, param2:String) : void
      {
         if(param1 > 0)
         {
            (descs[curDescID] as MTextField).setText(MLocale.g(param2) + " " + param1);
            curDescID = curDescID + 1;
         }
      }
      
      public function describeModule(param1:Module, param2:Boolean = false) : void
      {
         if(param2 || describedModule != param1)
         {
            describedModule = param1;
            noicePhase = 1.5;
            if(param1)
            {
               descT.setText(MLocale.g(param1.name));
               curDescID = 0;
               descField(param1.HP,"HP:");
               descField(param1.range,"RANGE:");
               descField(param1.damage,"DAMAGE:");
               descField(param1.firerate,"FIRERATE:");
               descField(param1.fuel,"FUEL:");
               descField(param1.capacity,"CAPACITY:");
               while(curDescID < 4)
               {
                  (descs[curDescID++] as MTextField).setText("");
               }
               descSpec.setText(MLocale.g(param1.specialDesc));
               portrait.visible = true;
            }
            else
            {
               descT.setText("");
               desc1.setText("");
               desc2.setText("");
               desc3.setText("");
               desc4.setText("");
               descSpec.setText("");
               portrait.visible = false;
            }
         }
      }
      
      override public function onMouseMove(param1:Number, param2:Number) : void
      {
         var _loc3_:Number = NaN;
         var _loc4_:Number = NaN;
         if(dragModule)
         {
            _loc3_ = downMouseX - param1;
            _loc4_ = downMouseY - param2;
            if(_loc3_ * _loc3_ + _loc4_ * _loc4_ > 900)
            {
               isClick = false;
            }
            if(cellAt(param1,param2) == 2 && playerShip.canAddModule(dragModule))
            {
               param1 = int((param1 - playerShip.x + 1225) / 50) * 50 + playerShip.x - 1200;
               param2 = int((param2 - playerShip.y + 1225) / 50) * 50 + playerShip.y - 1200;
            }
            dragModule.toX = param1;
            dragModule.toY = param2;
         }
         else
         {
            overedModule = getModuleUnderMouse();
         }
      }
      
      public function refreshStats() : void
      {
         if(fuelCounter)
         {
            fuelCounter.setText(playerShip.getMaxFuel().toString());
            capacityCounter.setText(playerShip.getCapacity().toString());
            shieldCounter.setText(playerShip.getFullHP().toString());
         }
      }
      
      override public function onMouseUp(param1:Number, param2:Number) : void
      {
         if(dragModule)
         {
            if(cellAt(param1,param2) == 2)
            {
               playerShip.addModule(dragModule);
               playerShip.refreshDeco();
               refreshStats();
               if(playerShip.allModules.length == 43)
               {
                  AchievementButton.giveIt("MAXSHIP");
               }
               Sounder.snd(34);
            }
            else if(dragModule is Cabin || playerShip.getMaxFuel() < 1)
            {
               Sounder.snd(34);
               playerShip.revertModule(dragModule);
               playerShip.addModule(dragModule);
               playerShip.refreshDeco();
               refreshStats();
            }
            else
            {
               Sounder.snd(36);
               storeModule(dragModule);
            }
            dragModule = null;
         }
      }
      
      public function storeModule(param1:Module, param2:Boolean = true) : void
      {
         param1.x -= storage.x;
         param1.y -= storage.y;
         storage.addChild(param1);
         storage.childrens.sortOn("price",16);
         if(param2)
         {
            arangeStoredModules();
         }
      }
      
      private function arangeStoredModules() : void
      {
         var _loc1_:Number = -50;
         var _loc3_:Number = -110;
         var _loc2_:Number = 50;
         var _loc5_:int = (storage.childrens.length - 1) / 3;
         var _loc4_:Number = Math.min(50,int(235 / _loc5_));
         for each(var _loc6_:Module in storage.childrens)
         {
            _loc6_.toX = _loc1_;
            _loc6_.toY = _loc3_;
            _loc1_ += _loc2_;
            if(_loc1_ > 50.01)
            {
               _loc1_ = -50;
               _loc3_ += _loc4_;
            }
         }
      }
      
      public function unstoreModule(param1:Module) : void
      {
         param1.x += storage.x;
         param1.y += storage.y;
         dragLayer.addChild(param1);
         arangeStoredModules();
      }
      
      public function cellAt(param1:Number, param2:Number) : int
      {
         var _loc4_:Number = NaN;
         var _loc5_:Number = NaN;
         if(!port)
         {
            return -1;
         }
         var _loc3_:int = -1;
         try
         {
            _loc4_ = param1 - port.x;
            _loc5_ = param2 - port.y;
            if(_loc4_ >= 0 && _loc5_ >= 0)
            {
               _loc3_ = int(tp.imageToType(port.getTile(_loc4_ / 50,_loc5_ / 50)));
            }
         }
         catch(e:Error)
         {
         }
         return _loc3_;
      }
      
      public function updateCounters() : void
      {
         starsCounter.setText(Hangar.stars.toString());
         ironCounter.setText(Hangar.iron.toString());
      }
   }
}

