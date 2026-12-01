package gameObjects
{
   import engine.Lib;
   import engine.MButton;
   import engine.MDisplayObject;
   import engine.MSprite;
   import engine.MStage;
   import engine.MTextField;
   import engine.ads.InAppPurc;
   import engine.sound.Sounder;
   import engine.system.MLocale;
   import engine.system.Settings;
   import flash.geom.Point;
   import gameObjects.scenes.GameplayScene;
   import gameObjects.scenes.Hangar;
   
   public class ShopItem extends MSprite
   {
      
      private static var helpLabel:MSprite;
      
      private static var currentPremiumModule:Module;
      
      private static var needShopRenew:Boolean = false;
      
      private static var inapsInited:Boolean = false;
      
      private static var tmpModule:Module;
      
      private static var all:Array = [];
      
      private static var buyedNowModules:Array = [];
      
      private static var selledModules:Array = [];
      
      public var module:Module;
      
      public var buyButton:MButton;
      
      public var moduleBtn:MButton;
      
      public var price:MTextField;
      
      public var prbg:MSprite;
      
      private var newLabel:MSprite;
      
      public function ShopItem()
      {
         super();
      }
      
      public static function buyCrystals() : void
      {
         InAppPurc.buy(MButton.clickedButton.name);
      }
      
      private static function getItemByPurchaseID(param1:String) : ShopItem
      {
         for each(var _loc2_:ShopItem in all)
         {
            if(_loc2_.module.getInapId().toLocaleLowerCase() == param1.toLocaleLowerCase())
            {
               return _loc2_;
            }
         }
         return null;
      }
      
      public static function alertNeed(param1:Array) : Boolean
      {
         for each(var _loc2_:Point in param1)
         {
            if(!Settings.read("b" + _loc2_.x + "-" + _loc2_.y))
            {
               if(!tmpModule)
               {
                  tmpModule = new Module();
               }
               tmpModule.type = _loc2_.x;
               tmpModule.level = _loc2_.y;
               if(!tmpModule.isPremium)
               {
                  Player.setModuleParameters(tmpModule);
                  var _temp_2:* = tmpModule.price;
                  var _loc3_:Hangar = Hangar;
                  if(_temp_2 <= gameObjects.scenes.Hangar._gold / -3 - 7)
                  {
                     return true;
                  }
               }
            }
         }
         return false;
      }
      
      public static function resetShop(param1:Array) : void
      {
         var _loc5_:ShopItem = null;
         helpLabel = null;
         needShopRenew = false;
         buyedNowModules.length = 0;
         selledModules.length = 0;
         all.length = 0;
         while(Hangar.currentScene.shopLayer.childrens.length)
         {
            (Hangar.currentScene.shopLayer.childrens[0] as MDisplayObject).remove();
         }
         var _loc6_:Number = 50;
         var _loc7_:Array = [];
         var _loc4_:Array = [];
         var _loc3_:Array = [];
         for each(var _loc2_:Point in param1)
         {
            _loc5_ = Lib.loadObject("shopItem");
            _loc5_.module = Module.getNew(_loc2_.x,_loc2_.y,0,0);
            _loc5_.moduleBtn.addChild(_loc5_.module);
            if(_loc5_.module.isPremium)
            {
               if(InAppPurc.isPurchased(_loc5_.module.getInapId()))
               {
                  Lib.disposeObjectAndChildrens(_loc5_);
                  continue;
               }
               _loc5_.price.setText(Module.premPrices[_loc5_.module.level]);
            }
            else
            {
               _loc5_.price.setText(_loc5_.module.price.toString());
            }
            Hangar.currentScene.shopLayer.addChild(_loc5_);
            if(_loc5_.module.isPremium)
            {
               _loc3_.push(_loc5_);
            }
            else if(_loc5_.module.isShooter)
            {
               _loc7_.push(_loc5_);
            }
            else
            {
               _loc4_.push(_loc5_);
            }
            _loc5_.refresh();
         }
         _loc6_ = addGroup("WEAPONS",_loc6_,_loc7_);
         _loc6_ = addGroup("SERVICES",_loc6_,_loc4_);
         if(Hangar.currentScene.restoreBtn)
         {
            Hangar.currentScene.restoreBtn.visible = _loc3_.length > 0;
         }
         if(_loc3_.length > 0)
         {
            _loc6_ = addGroup("PREMIUM",_loc6_,_loc3_,true);
         }
         Hangar.currentScene.shopLayer.fullArea.height = Math.max(480,_loc6_ + 67);
      }
      
      private static function addGroup(param1:String, param2:Number, param3:Array, param4:Boolean = false) : Number
      {
         var _loc5_:MTextField = Lib.loadObject("shopGroup") as MTextField;
         _loc5_.setText(MLocale.g(param1));
         _loc5_.y = param2;
         Hangar.currentScene.shopLayer.addChild(_loc5_);
         param2 += 50;
         if(param4)
         {
            param2 += 32;
         }
         var _loc6_:Number = 300;
         for each(var _loc7_:ShopItem in param3)
         {
            if(_loc6_ > 700)
            {
               _loc6_ = 300;
               param2 += 120;
            }
            _loc7_.x = _loc6_;
            _loc7_.y = param2;
            _loc6_ += 95;
         }
         return param2 + 120;
      }
      
      public static function refreshAll() : void
      {
         for each(var _loc1_:ShopItem in all)
         {
            _loc1_.refresh();
         }
      }
      
      public static function showNoEnoughtCrystals() : void
      {
         MStage.showQuestion(MLocale.g("NOCRYSTALS"),MLocale.g("NOCRYSTALS_M"),MLocale.g("YES"),showCrystalsShop,MLocale.g("NO"));
      }
      
      public static function showCrystalsShop() : void
      {
         MStage.makeItModal(Lib.loadObject("crystalShop"));
      }
      
      public static function hideNewHelpAll() : void
      {
         for each(var _loc1_:ShopItem in all)
         {
            hideNewHelp(_loc1_.module.level,_loc1_.module.type);
         }
      }
      
      public static function hideNewHelp(param1:int, param2:int) : void
      {
         var _loc3_:int = 0;
         _loc3_ = param1;
         while(_loc3_ > 0)
         {
            Settings.write("b" + param2 + "-" + _loc3_,true);
            _loc3_--;
         }
      }
      
      private function onPurchaseCrystals(param1:Boolean, param2:String) : void
      {
         if(!InAppPurc.isPurchased(param2))
         {
            switch(param2.toUpperCase())
            {
               case "CRYST_1":
                  Hangar.crystals += 100;
                  GameplayScene.crystalsR += 10;
                  GameplayScene.crystalsG += 10;
                  GameplayScene.crystalsB += 10;
                  break;
               case "CRYST_2":
                  Hangar.crystals += 250;
                  GameplayScene.crystalsR += 25;
                  GameplayScene.crystalsG += 25;
                  GameplayScene.crystalsB += 25;
                  break;
               case "CRYST_3":
                  Hangar.crystals += 700;
                  GameplayScene.crystalsR += 70;
                  GameplayScene.crystalsG += 70;
                  GameplayScene.crystalsB += 70;
                  break;
               case "CRYST_4":
                  Hangar.crystals += 2000;
                  GameplayScene.crystalsR += 200;
                  GameplayScene.crystalsG += 200;
                  GameplayScene.crystalsB += 200;
            }
            Hangar.currentScene.refreshCounters();
         }
      }
      
      private function onPurchaseModule(param1:Boolean, param2:String) : void
      {
         var _loc3_:ShopItem = null;
         if(!InAppPurc.isPurchased(param2))
         {
            _loc3_ = getItemByPurchaseID(param2);
            if(!_loc3_)
            {
               return;
            }
            addModule(_loc3_.module);
            needShopRenew = true;
         }
      }
      
      private function initInaps() : void
      {
         var _loc1_:String = null;
         if(!inapsInited)
         {
            InAppPurc.addOnPurchaseListener("PLASMA1",onPurchaseModule);
            InAppPurc.addOnPurchaseListener("PLASMA3",onPurchaseModule);
            InAppPurc.addOnPurchaseListener("PLASMA5",onPurchaseModule);
            InAppPurc.addOnPurchaseListener("PLASMA10",onPurchaseModule);
            InAppPurc.addOnPurchaseListener("CABIN_15",onPurchaseModule);
            InAppPurc.addOnPurchaseListener("CABIN_25",onPurchaseModule);
            InAppPurc.addOnPurchaseListener("CABIN_35",onPurchaseModule);
            InAppPurc.addOnPurchaseListener("CRYST_1",onPurchaseCrystals);
            InAppPurc.addOnPurchaseListener("CRYST_2",onPurchaseCrystals);
            InAppPurc.addOnPurchaseListener("CRYST_3",onPurchaseCrystals);
            InAppPurc.addOnPurchaseListener("CRYST_4",onPurchaseCrystals);
            _loc1_ = "MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKCAQEAkzOLghWmvzcAlkOtNN4YscXN1JjiAp9KyZz0Qc8Zbn252IkDOCY9AGvw+9pFH+L9xzCD/o3OJQ0YVCBz6qNC+Pfhg+Bqv22DvCwUOaodx5ngrDU3ywPmWp2R03Us2cDuwNYpMhCNqSHFfleSb4f4BGHJ+ijdQ2I6tmhO+bpUwBsKfEyUrvqGenv6rlCgLHrEF9HYsYIvkg62iMno098j5Kec311jAYjFWRhbuo1dtLZM1rQ/SKQ1DAIcddDY4W7N3RXpcWpLMPDNpnKtj7BA7vHbORK1G4AYvymYRfXXmqwBfECjI2CbEjrJr1aEfGXQE/kyDmnT6bY7CGQ8bSvNXwIDAQAB";
            InAppPurc.initInAps(_loc1_,"");
            inapsInited = true;
         }
      }
      
      override public function constructor() : void
      {
         initInaps();
         newLabel = null;
         buyButton.callback = onClick;
         moduleBtn.callback = onClickModule;
         all.push(this);
      }
      
      override public function update() : void
      {
         if(needShopRenew)
         {
            resetShop(Hangar.getUnlockedModules());
         }
      }
      
      private function refresh() : void
      {
         if(module.isPremium)
         {
            prbg.frame = 1;
         }
         else if(!newLabel && !Settings.read("b" + module.type + "-" + module.level))
         {
            newLabel = Lib.loadObject("shopItemNew") as MSprite;
            addChild(newLabel);
         }
      }
      
      private function onClickModule() : void
      {
         Hangar.currentScene.descModule(module);
         Hangar.currentScene.shopLayer.scrollTo(this);
         var _temp_2:*;
         var _loc1_:Hangar;
         if(!module.isPremium && ((_temp_2 = module.price,_loc1_ = Hangar,_temp_2 <= gameObjects.scenes.Hangar._gold / -3 - 7)) && !Settings.read("BUYHELPED"))
         {
            if(!helpLabel)
            {
               helpLabel = Lib.loadObject("shopItemHelp") as MSprite;
            }
            addChild(helpLabel);
         }
      }
      
      private function onClick() : void
      {
         var _loc1_:Module = null;
         onClickModule();
         if(module.isPremium)
         {
            currentPremiumModule = module;
            InAppPurc.buy(module.getInapId());
         }
         else
         {
            var _temp_2:* = module.price;
            var _loc2_:Hangar = Hangar;
            if(_temp_2 > gameObjects.scenes.Hangar._gold / -3 - 7)
            {
               Sounder.snd(15);
               showNoEnoughtCrystals();
            }
            else
            {
               _loc1_ = addModule(module);
               Hangar.crystals -= _loc1_.price;
               Hangar.currentScene.refreshCounters();
               Coin.spawn();
               if(newLabel)
               {
                  newLabel.remove();
                  newLabel = null;
               }
               Settings.write("BUYHELPED",true);
               hideNewHelp(module.level,module.type);
               if(helpLabel)
               {
                  helpLabel.remove();
                  helpLabel = null;
               }
               Sounder.snd(18);
               refreshAll();
            }
         }
      }
      
      private function addModule(param1:Module) : Module
      {
         if(param1.isPremium)
         {
            Hangar.markPremiumModuleAsHave(param1.type,param1.level);
         }
         var _loc2_:Module = Module.getNew(param1.type,param1.level,x_Global,y_Global);
         buyedNowModules.push(_loc2_);
         Hangar.currentScene.modulesLayer.addChild(_loc2_);
         Hangar.currentScene.defaultAcceptor.accept(_loc2_);
         return _loc2_;
      }
   }
}

