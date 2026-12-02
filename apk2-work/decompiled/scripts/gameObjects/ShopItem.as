package gameObjects
{
   import engine.Lib;
   import engine.MButton;
   import engine.MDisplayObjectContainer;
   import engine.MSprite;
   import engine.MTextField;
   import engine.ads.GoogleAnality;
   import engine.ads.InAppPurc;
   import engine.sound.Sounder;
   import engine.system.Settings;
   import gameObjects.scenes.Hangar;
   import gameObjects.scenes.SceneBase;
   import gameObjects.scenes.Shop;
   
   public class ShopItem extends MDisplayObjectContainer
   {
      
      public static var allItems:Array = [];
      
      public var lock:MSprite;
      
      public var plank:MSprite;
      
      public var price:MTextField;
      
      public var m:Module;
      
      public var btn:MButton;
      
      public var isUnlocked:Boolean;
      
      public function ShopItem()
      {
         super();
         allItems.push(this);
      }
      
      public static function initAll() : void
      {
         var _loc1_:int = 0;
         var _loc3_:int = 0;
         for each(var _loc2_:ShopItem in allItems)
         {
            if(_loc2_.parent)
            {
               _loc2_.init();
               if(_loc2_.m)
               {
                  _loc1_ += _loc2_.m.price;
                  _loc3_ += _loc2_.m.unlockPrice;
               }
            }
         }
         trace("total iron price: " + _loc1_);
         trace("total stars price: " + _loc3_);
      }
      
      public static function refreshAll() : void
      {
         Shop.refreshAlerts();
         for each(var _loc1_:ShopItem in allItems)
         {
            if(_loc1_.parent)
            {
               _loc1_.updateBtnText();
            }
         }
      }
      
      override public function constructor() : void
      {
         m = null;
      }
      
      private function onBuy() : void
      {
         var _loc1_:Module = null;
         if(isPremium())
         {
            InAppPurc.buy(name + "_m");
            GoogleAnality.trackEvent("System","purchase",name);
         }
         else if(isUnlocked)
         {
            Hangar.iron -= m.price;
            _loc1_ = SceneBase.addModuleInitial(name,100,100);
            _loc1_.x = m.x_Global;
            _loc1_.y = m.y_Global;
            SceneBase.currentScene.storeModule(_loc1_);
         }
         else
         {
            switch(name)
            {
               case "mod_cabin2":
                  Hangar.portSize = 2;
                  Hangar.replaceCabin(name);
                  break;
               case "mod_cabin3":
                  Hangar.portSize = 3;
                  Hangar.replaceCabin(name);
                  break;
               case "mod_cabin4":
                  Hangar.portSize = 4;
                  Hangar.replaceCabin(name);
            }
            Hangar.stars -= m.unlockPrice;
            isUnlocked = true;
            updateBtnText();
            Settings.write(name,true);
            Sounder.snd(30);
         }
         Coin.spawn();
         SceneBase.currentScene.updateCounters();
         refreshAll();
      }
      
      private function init() : void
      {
         if(m)
         {
            if(m.name != name)
            {
               m.remove();
               m = null;
            }
         }
         if(name && !m)
         {
            m = Lib.loadObject(name);
            if(m)
            {
               addChildAt(m,0);
               m.x = 0;
               m.y = 0;
               m.toX = 0;
               m.toY = 0;
               m.landing();
            }
         }
         if(m.unlockPrice == 0)
         {
            isUnlocked = true;
         }
         else
         {
            isUnlocked = Settings.read(name,false);
         }
         updateBtnText();
         btn.callback = onBuy;
      }
      
      private function isPremium() : Boolean
      {
         return m.isPremium();
      }
      
      private function isAlreadyBuyed() : Boolean
      {
         if(SceneBase.currentScene)
         {
            if(SceneBase.currentScene.storage)
            {
               for each(var _loc1_:Module in SceneBase.currentScene.storage.childrens)
               {
                  if(_loc1_.name == m.name)
                  {
                     return true;
                  }
               }
            }
            for each(_loc1_ in Hangar.instance.ship.allModules)
            {
               if(_loc1_.name == m.name)
               {
                  return true;
               }
            }
         }
         return false;
      }
      
      private function updateBtnText() : void
      {
         if(isUnlocked)
         {
            if(isPremium())
            {
               if(isAlreadyBuyed())
               {
                  visible = false;
               }
               plank.animation = 0;
               price.setText("$0.99");
            }
            else
            {
               plank.animation = 82;
               price.setText(m.price.toString());
            }
            btn.label.setTranslatableText("BUY");
            if(m.price <= Hangar.iron)
            {
               btn.enabled = true;
               btn.animation = 71;
            }
            else
            {
               btn.enabled = false;
               btn.animation = 72;
            }
            btn.visible = m.price != 0;
            lock.visible = false;
         }
         else
         {
            if(Shop.modulePow(name) == 0)
            {
               btn.visible = !Shop.worseLocked(parent.childrens,name + "4");
            }
            else
            {
               btn.visible = !Shop.worseLocked(parent.childrens,name);
            }
            plank.animation = 83;
            price.setText(m.unlockPrice.toString());
            if(m.price == 0)
            {
               btn.label.setTranslatableText("BUY");
            }
            else
            {
               btn.label.setTranslatableText("ONLOCK");
            }
            if(m.unlockPrice <= Hangar.stars)
            {
               btn.enabled = true;
               btn.animation = 157;
            }
            else
            {
               btn.enabled = false;
               btn.animation = 72;
            }
            lock.visible = true;
         }
         if(m.price == 0)
         {
            if(!isUnlocked && Shop.unlockedBetter(parent.childrens,name))
            {
               btn.visible = false;
               lock.visible = false;
            }
         }
         price.visible = btn.visible;
         plank.visible = btn.visible;
      }
   }
}

