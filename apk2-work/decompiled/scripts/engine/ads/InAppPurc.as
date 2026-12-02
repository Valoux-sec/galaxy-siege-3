package engine.ads
{
   import com.milkmangames.nativeextensions.android.*;
   import com.milkmangames.nativeextensions.android.events.*;
   import engine.MEngine;
   import engine.MStage;
   import engine.system.MLocale;
   import engine.system.Settings;
   import flash.utils.clearTimeout;
   import flash.utils.setTimeout;
   
   public class InAppPurc
   {
      
      private static var iapsReady:Boolean = false;
      
      private static var inited:Boolean = false;
      
      private static var APPLICATION_ID:String = "";
      
      private static var listenersCount:int = 0;
      
      private static var listenersAdded:Boolean = false;
      
      private static var emulationTimeoutID:uint;
      
      private static var emulationBuyID:String;
      
      private static var inventoryLoadedCalback:Function;
      
      private static var isIosPurchasesRestoring:Boolean;
      
      private static var listeners:Array = [];
      
      public function InAppPurc()
      {
         super();
      }
      
      public static function initInAps(param1:String, param2:String) : void
      {
         if(inited)
         {
            return;
         }
         if(!listenersAdded)
         {
            throw new Error("inaps no inited: Add listeners first");
         }
         try
         {
            inited = true;
            if(!AndroidIAB.isSupported())
            {
               MEngine.debugOut("Android Billing is not supported on this platform.");
               return;
            }
            MEngine.debugOut("initializing Android billing..");
            AndroidIAB.create();
            MEngine.debugOut("AndroidIAB Initialized.");
            AndroidIAB.androidIAB.addEventListener("iabBillingServiceReady",onServiceReady);
            AndroidIAB.androidIAB.addEventListener("iabPurchaseSucceeded",onPurchaseSuccessAndr);
            AndroidIAB.androidIAB.addEventListener("iabPurchaseFailed",onPurchaseFailedAndr);
            AndroidIAB.androidIAB.addEventListener("INVENTORY_LOADED",onInventoryLoadedAndr);
            AndroidIAB.androidIAB.addEventListener("INVENTORY_FAILED",onInventoryFailedAndr);
            AndroidIAB.androidIAB.addEventListener("CONSUME_SUCCEEDED",onConsumeSuccessAndr);
            AndroidIAB.androidIAB.addEventListener("CONSUME_FAILED",onConsumeFailedAndr);
            MEngine.debugOut("starting billing service...");
            AndroidIAB.androidIAB.startBillingService(param1);
            MEngine.debugOut("Waiting for biling response...");
         }
         catch(e:Error)
         {
            MEngine.debugOut("InApsInit error: " + e.getStackTrace());
         }
      }
      
      private static function onProducts(param1:*) : void
      {
         if(param1.validProducts.length != listenersCount)
         {
            MEngine.debugOut("NOT ALL PRODUCTS LOADED");
         }
         for each(var _loc2_ in param1.validProducts)
         {
            MEngine.debugOut("ID: " + _loc2_.productId);
         }
         MEngine.debugOut("Loaded " + param1.validProducts.length + " Products.");
      }
      
      private static function onProductsFailed(param1:*) : void
      {
         MEngine.debugOut("error loading products: " + param1.text);
      }
      
      public static function addOnPurchaseListener(param1:String, param2:Function) : void
      {
         if(param2.length != 1 && param2.length != 2)
         {
            throw new Error("listener must have 1 or 2 perameters (isRestore:Boolean, item_id:String).");
         }
         if(!listeners[param1.toLowerCase()])
         {
            listeners[param1.toLowerCase()] = param2;
            listenersCount = listenersCount + 1;
            listenersAdded = true;
         }
      }
      
      public static function buy(param1:String) : void
      {
         if(iapsReady)
         {
            MStage.showWaitScreen();
            MEngine.debugOut("Andr start purchase of item \'" + param1 + "\'...");
            AndroidIAB.androidIAB.purchaseItem(param1.toLowerCase());
            MEngine.debugOut("andr Waiting for purchase response...");
         }
         else
         {
            MEngine.debugOut("Inaps not ready.");
         }
      }
      
      public static function consume(param1:String) : void
      {
         if(iapsReady)
         {
            MEngine.debugOut("Andr start consume of item \'" + param1 + "\'...");
            AndroidIAB.androidIAB.consumeItem(param1.toLowerCase());
            MEngine.debugOut("andr Waiting for consume response...");
         }
      }
      
      public static function restorePurchases(param1:Function) : void
      {
         if(iapsReady)
         {
            inventoryLoadedCalback = param1;
            MStage.showWaitScreen();
            MEngine.debugOut("Andr start purchases restoring...");
            AndroidIAB.androidIAB.loadPlayerInventory();
            MEngine.debugOut("andr Waiting for purchases restoring...");
         }
      }
      
      public static function clearEmulation() : void
      {
         if(emulationBuyID)
         {
            clearTimeout(emulationTimeoutID);
            emulationBuyID = null;
         }
      }
      
      private static function onEmulateBuy() : void
      {
         MStage.modalDialogRemove();
         onPurchaseId(emulationBuyID);
         emulationBuyID = null;
      }
      
      private static function onEmulateRestore() : void
      {
         MStage.modalDialogRemove();
         for(var _loc1_:String in listeners)
         {
            onPurchaseId(_loc1_,true);
         }
         emulationBuyID = null;
      }
      
      public static function isPurchased(param1:String) : Boolean
      {
         return Settings.readPermanent("BUYED_" + param1.toLowerCase(),false);
      }
      
      private static function onPurchaseId(param1:String, param2:Boolean = false) : void
      {
         var _loc3_:Boolean = false;
         MEngine.debugOut("onPurchaseSuccessAndr " + param1);
         param1 = param1.toLowerCase();
         var _loc4_:Function = listeners[param1] as Function;
         if(_loc4_ != null)
         {
            try
            {
               if(_loc4_.length > 1)
               {
                  _loc3_ = _loc4_(param2,param1);
               }
               else
               {
                  _loc3_ = _loc4_(param2);
               }
            }
            catch(error:Error)
            {
               MEngine.debugOut(error.message);
               MEngine.debugOut(error.name);
               MEngine.debugOut(error.getStackTrace());
               MStage.showQuestion(MLocale.g("PURCHERROR_T"),MLocale.g("PURCHERROR"),MLocale.g("OK"));
               return;
            }
            MEngine.debugOut("Purchase processed.");
            AdMobManager.disableAdsPermanently();
            if(!_loc3_ && !MStage.modalDialog)
            {
               MStage.showQuestion(MLocale.g("PURCHOK_T"),MLocale.g("PURCHOK"),MLocale.g("OK"));
            }
            Settings.writePermanent("BUYED_" + param1,true);
         }
      }
      
      private static function onServiceReady(param1:*) : void
      {
         MEngine.debugOut("Service ready. Loading inventory...");
         AndroidIAB.androidIAB.loadPlayerInventory();
      }
      
      private static function onPurchaseSuccessAndr(param1:*) : void
      {
         MStage.modalDialogRemove();
         MEngine.debugOut("onPurchaseSuccessAndr " + param1.itemId);
         onPurchaseId(param1.itemId);
      }
      
      private static function onInventoryLoadedAndr(param1:*) : void
      {
         if(!iapsReady)
         {
            iapsReady = true;
            return;
         }
         MStage.modalDialogRemove();
         MEngine.debugOut("Inventory loaded...");
         var _loc2_:Boolean = false;
         var _loc3_:Vector.<*> = param1.purchases;
         if(_loc3_)
         {
            for each(var _loc4_ in _loc3_)
            {
               _loc2_ = true;
            }
            if(_loc2_)
            {
               inventoryLoadedCalback();
            }
            for each(_loc4_ in _loc3_)
            {
               try
               {
                  MEngine.debugOut("Item ID loaded: " + _loc4_["itemId"]);
                  onPurchaseId(_loc4_["itemId"],true);
               }
               catch(e:Error)
               {
                  MEngine.debugOut("Item restoring process error: " + _loc4_["itemId"]);
               }
            }
         }
         if(!_loc2_)
         {
            MStage.hideQuestion();
         }
      }
      
      private static function onPurchaseFailedAndr(param1:*) : void
      {
         MEngine.debugOut("android purchase error: " + param1.text);
         MStage.showQuestion(MLocale.g("PURCHERROR_T"),MLocale.g("PURCHERROR"),MLocale.g("OK"));
      }
      
      private static function onInventoryFailedAndr(param1:*) : void
      {
         MEngine.debugOut("android inventory load error: " + param1.text);
         MStage.showQuestion(MLocale.g("PURCHERROR_T"),MLocale.g("PURCHERROR"),MLocale.g("OK"));
      }
      
      private static function onConsumeFailedAndr(param1:*) : void
      {
         MEngine.debugOut("android consume error: " + param1.text);
      }
      
      private static function onConsumeSuccessAndr(param1:*) : void
      {
         MEngine.debugOut("android consume ok: " + param1.text);
      }
      
      private static function onInventoryLoadedIOS(param1:*) : void
      {
         MEngine.debugOut("Items loaded");
         MStage.modalDialogRemove();
      }
      
      private static function onInventoryFailedIOS(param1:*) : void
      {
         MEngine.debugOut("IOS inventory load error: " + param1.text);
         MStage.showQuestion(MLocale.g("PURCHERROR_T"),param1.text,MLocale.g("OK"));
      }
      
      private static function onPurchaseSuccessIos(param1:*) : void
      {
         MStage.modalDialogRemove();
         onPurchaseId(param1.productId,isIosPurchasesRestoring);
      }
      
      private static function onPurchaseCancel(param1:*) : void
      {
         MEngine.debugOut("ios purchase cancel.");
         MStage.hideQuestion();
      }
      
      private static function onPurchaseFailedIos(param1:*) : void
      {
         MEngine.debugOut("ios purchase error: " + param1.text);
         MStage.showQuestion(MLocale.g("PURCHERROR_T"),param1.text,MLocale.g("OK"));
      }
   }
}

