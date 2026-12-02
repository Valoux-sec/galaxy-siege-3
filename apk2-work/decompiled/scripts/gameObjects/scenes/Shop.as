package gameObjects.scenes
{
   import engine.Lib;
   import engine.MButton;
   import engine.MDisplayObject;
   import engine.MDisplayObjectContainer;
   import engine.ads.InAppPurc;
   import engine.system.stepTo;
   import gameObjects.Coin;
   import gameObjects.Module;
   import gameObjects.ShopItem;
   import gameObjects.Taker;
   
   public class Shop extends SceneBase
   {
      
      public static var inst:Shop;
      
      public static var alreadyExistPremiumModules:Array = [];
      
      public var tab1:MDisplayObjectContainer;
      
      public var tab2:MDisplayObjectContainer;
      
      public var tab3:MDisplayObjectContainer;
      
      public var sellPanel:MDisplayObjectContainer;
      
      public var tabBtn1:MButton;
      
      public var tabBtn2:MButton;
      
      public var tabBtn3:MButton;
      
      private var currentTab:int = 0;
      
      public function Shop()
      {
         super();
      }
      
      public static function initShop() : void
      {
         if(!inst)
         {
            inst = Lib.loadScene("shop") as Shop;
         }
         ShopItem.initAll();
      }
      
      public static function repairPurchasesClick() : void
      {
         var m:Module;
         alreadyExistPremiumModules.length = 0;
         for each(m in SceneBase.currentScene.storage.childrens)
         {
            if(m.isPremium())
            {
               alreadyExistPremiumModules.push(m);
            }
         }
         for each(m in Hangar.instance.ship.allModules)
         {
            if(m.isPremium())
            {
               alreadyExistPremiumModules.push(m);
            }
         }
         InAppPurc.restorePurchases((function():*
         {
            var beforeRestoring:Function;
            return beforeRestoring = function():void
            {
            };
         })());
      }
      
      public static function shopNeedAlert() : Boolean
      {
         return tabNeedAlert(inst.tab1) || tabNeedAlert(inst.tab2) || tabNeedAlert(inst.tab3);
      }
      
      private static function tabNeedAlert(param1:MDisplayObjectContainer) : Boolean
      {
         var _loc2_:ShopItem = null;
         for each(var _loc3_:MDisplayObject in param1.childrens)
         {
            _loc2_ = _loc3_ as ShopItem;
            if(_loc2_ && _loc2_.btn.visible)
            {
               if(!_loc2_.isUnlocked)
               {
                  if(_loc2_.m.unlockPrice <= Hangar.stars)
                  {
                     return true;
                  }
               }
               else if(_loc2_.m.price > 0 && _loc2_.m.price <= Hangar.iron)
               {
                  if(!unlockedBetter(param1.childrens,_loc2_.name))
                  {
                     if(modulePow(_loc2_.name) == 0)
                     {
                        return !(inst.listContainModule(playerShip.allModules,_loc2_.name) || inst.listContainModule(inst.storage.childrens,_loc2_.name));
                     }
                     return true;
                  }
               }
            }
         }
         return false;
      }
      
      public static function refreshAlerts() : void
      {
         inst._refreshAlerts();
      }
      
      public static function unlockedBetter(param1:Array, param2:String) : Boolean
      {
         var _loc5_:ShopItem = null;
         var _loc6_:int = 0;
         var _loc4_:int = modulePow(param2);
         var _loc3_:String = param2.substr(0,param2.length - 1);
         for each(var _loc7_:MDisplayObject in param1)
         {
            _loc5_ = _loc7_ as ShopItem;
            if(_loc5_)
            {
               if(_loc5_.isUnlocked)
               {
                  if(_loc5_.name.indexOf(_loc3_) == 0)
                  {
                     _loc6_ = modulePow(_loc5_.name);
                     if(_loc6_ > _loc4_)
                     {
                        return true;
                     }
                  }
               }
            }
         }
         return false;
      }
      
      public static function modulePow(param1:String) : int
      {
         var _loc2_:int = 0;
         try
         {
            _loc2_ = parseInt(param1.substr(param1.length - 1));
         }
         catch(e:Error)
         {
         }
         return _loc2_;
      }
      
      public static function worseLocked(param1:Array, param2:String) : Boolean
      {
         var _loc5_:ShopItem = null;
         var _loc6_:int = 0;
         param1 = [].concat(inst.tab1.childrens).concat(inst.tab2.childrens).concat(inst.tab3.childrens);
         var _loc4_:int = 0;
         try
         {
            _loc4_ = parseInt(param2.substr(param2.length - 1));
         }
         catch(e:Error)
         {
         }
         var _loc3_:String = param2.substr(0,param2.length - 1);
         for each(var _loc7_:MDisplayObject in param1)
         {
            _loc5_ = _loc7_ as ShopItem;
            if(_loc5_)
            {
               _loc6_ = 0;
               try
               {
                  _loc6_ = parseInt(_loc5_.name.substr(_loc5_.name.length - 1));
               }
               catch(e:Error)
               {
               }
               if(_loc6_ > 0 && _loc6_ == _loc4_ - 1)
               {
                  if(!_loc5_.isUnlocked)
                  {
                     return true;
                  }
               }
            }
         }
         return false;
      }
      
      override public function onShow() : void
      {
         super.onShow();
         selection.select();
         ShopItem.initAll();
         _refreshAlerts();
         if(tabNeedAlert(tab1))
         {
            MButton.clickedButton = tabBtn1;
            swichTab();
         }
         else if(tabNeedAlert(tab2))
         {
            MButton.clickedButton = tabBtn2;
            swichTab();
         }
         else if(tabNeedAlert(tab3))
         {
            MButton.clickedButton = tabBtn3;
            swichTab();
         }
      }
      
      override public function onHide() : void
      {
         super.onHide();
      }
      
      public function swichTab() : void
      {
         tabBtn1.enabled = true;
         tabBtn2.enabled = true;
         tabBtn3.enabled = true;
         tabBtn1.animation = 80;
         tabBtn2.animation = 76;
         tabBtn3.animation = 74;
         selection.select();
         currentTab = MButton.clickedButton.tag;
         switch(currentTab)
         {
            case 0:
               tabBtn1.enabled = false;
               tabBtn1.animation--;
               break;
            case 1:
               tabBtn2.enabled = false;
               tabBtn2.animation--;
               break;
            case 2:
               tabBtn3.enabled = false;
               tabBtn3.animation--;
         }
         _refreshAlerts();
      }
      
      override public function update() : void
      {
         super.update();
         switch(currentTab)
         {
            case 0:
               showTab(tab1);
               hideTab(tab2);
               hideTab(tab3);
               break;
            case 1:
               showTab(tab2);
               hideTab(tab3);
               hideTab(tab1);
               break;
            case 2:
               showTab(tab3);
               hideTab(tab1);
               hideTab(tab2);
         }
         sellPanel.visible = true;
         sellPanel.y = stepTo(sellPanel.y,425,10);
      }
      
      private function iCanSoldIt(param1:Module) : Boolean
      {
         if(param1 is Taker)
         {
            if(listContainTaker(playerShip.allModules) || listContainTaker(storage.childrens))
            {
               return true;
            }
            return false;
         }
         return true;
      }
      
      private function listContainTaker(param1:Array) : Boolean
      {
         for each(var _loc2_ in param1)
         {
            if(_loc2_ is Taker)
            {
               return true;
            }
         }
         return false;
      }
      
      private function listContainModule(param1:Array, param2:String) : Boolean
      {
         var _loc3_:Module = null;
         for each(var _loc4_ in param1)
         {
            if(_loc4_ is Module)
            {
               _loc3_ = _loc4_ as Module;
               if(_loc3_.name == param2)
               {
                  return true;
               }
            }
         }
         return false;
      }
      
      override public function onMouseUp(param1:Number, param2:Number) : void
      {
         if(dragModule && !dragModule.isPremium())
         {
            if(Math.abs(dragModule.x_Global - sellPanel.x_Global) < 160)
            {
               if(Math.abs(dragModule.y_Global - sellPanel.y_Global) < 50)
               {
                  if(iCanSoldIt(dragModule))
                  {
                     Hangar.iron += dragModule.price / 2;
                     SceneBase.disposeModule(dragModule);
                     dragModule = null;
                     updateCounters();
                     ShopItem.refreshAll();
                     Coin.spawn();
                     selection.select();
                     describeModule(null);
                  }
               }
            }
         }
         super.onMouseUp(param1,param2);
      }
      
      private function hideTab(param1:MDisplayObjectContainer) : void
      {
         if(param1)
         {
            param1.alpha = stepTo(param1.alpha,0,0.1);
            if(param1.alpha == 0)
            {
               param1.visible = false;
            }
            else
            {
               param1.scale = stepTo(param1.scale,0,0.05);
               param1.r = stepTo(param1.r,1,0.02);
            }
         }
      }
      
      private function showTab(param1:MDisplayObjectContainer) : void
      {
         if(param1)
         {
            param1.visible = true;
            param1.scale = stepTo(param1.scale,1,0.05);
            param1.alpha = stepTo(param1.alpha,1,0.1);
            if(param1.r > 0)
            {
               param1.r = -param1.r;
            }
            param1.r = stepTo(param1.r,0,0.02);
         }
      }
      
      private function _refreshAlerts() : void
      {
         if(currentTab == 0)
         {
            tabBtn1.getChildrenByName("alert").visible = false;
         }
         else
         {
            tabBtn1.getChildrenByName("alert").visible = tabNeedAlert(tab1);
         }
         if(currentTab == 1)
         {
            tabBtn2.getChildrenByName("alert").visible = false;
         }
         else
         {
            tabBtn2.getChildrenByName("alert").visible = tabNeedAlert(tab2);
         }
         if(currentTab == 2)
         {
            tabBtn3.getChildrenByName("alert").visible = false;
         }
         else
         {
            tabBtn3.getChildrenByName("alert").visible = tabNeedAlert(tab3);
         }
      }
   }
}

