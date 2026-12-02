package gameObjects.scenes
{
   import engine.Lib;
   import engine.MButton;
   import engine.MDisplayObject;
   import engine.MDisplayObjectContainer;
   import engine.MEngine;
   import engine.MMovieClip;
   import engine.MStage;
   import engine.achievements.AchievementButton;
   import engine.ads.AdMobManager;
   import engine.sound.Sounder;
   import engine.system.Settings;
   import gameObjects.Cabin;
   import gameObjects.DragHelp;
   import gameObjects.ElectroWave;
   import gameObjects.MapSelector;
   import gameObjects.Module;
   import gameObjects.Soplo;
   
   public class Hangar extends SceneBase
   {
      
      public static var portSize:int = 1;
      
      public static var unlimMode:Boolean = false;
      
      public static var currentPlanet:String = "level1";
      
      public static var containersCount:int = 1;
      
      public static var SEED:int;
      
      public static var iron:int = 0;
      
      public static var stars:int = 0;
      
      public static var instance:Hangar;
      
      public static var needLoading:Boolean;
      
      public static var needElectro:Boolean = true;
      
      private static var needAdShow:Boolean = false;
      
      public var shopBtn:MButton;
      
      public var containersPlace:MDisplayObjectContainer;
      
      public var contHelp:MMovieClip;
      
      public var launchHelp:MMovieClip;
      
      public var dragHelp:DragHelp;
      
      public function Hangar()
      {
         super();
         instance = this;
         SEED = 0;
         while(SEED < 6243)
         {
            SEED = Math.random() * 65000;
         }
      }
      
      private static function onDeactivate() : void
      {
         if(MStage.currentScene is SceneBase)
         {
            save();
         }
      }
      
      public static function replaceCabin(param1:String) : void
      {
         playerShip.removeModule(playerShip.cabin);
         var _loc2_:Cabin = Lib.loadObject(param1) as Cabin;
         _loc2_.x = playerShip.cabin.x;
         _loc2_.y = playerShip.cabin.y;
         _loc2_.toX = _loc2_.x;
         _loc2_.toY = _loc2_.y;
         SceneBase.disposeModule(playerShip.cabin);
         playerShip.cabin = null;
         playerShip.addModule(_loc2_);
         playerShip.cabin = _loc2_;
         save();
      }
      
      public static function save() : void
      {
         var _loc1_:MapSelector = MapScene.getCurrentPlanet();
         Settings.write("portSize",portSize);
         Settings.write("iron",iron);
         Settings.write("stars",stars);
         Settings.write("SEED",SEED);
         Settings.write("currentLevel",GameplayScene.currentLevel);
         Settings.write("currentPlanet",currentPlanet);
         Settings.write("containers",Hangar.containersCount);
         var _loc2_:String = currentPlanet;
         _loc1_.levelStarsMinDist = GameplayScene.levelStarsMinDist;
         _loc1_.levelIronMinDist = GameplayScene.levelIronMinDist;
         _loc1_.levelIrons = GameplayScene.levelIrons;
         _loc1_.levelStars = GameplayScene.levelStars;
         _loc1_.maxDistance = GameplayScene.maxDistance;
         _loc1_.containerTaked = GameplayScene.containerTaked;
         _loc1_.save();
         instance.ship.save();
         SceneBase.currentScene.saveStoredModules();
      }
      
      public static function load() : void
      {
         portSize = Settings.read("portSize",1);
         iron = Settings.read("iron",0);
         stars = Settings.read("stars",0);
         SEED = Settings.read("SEED",SEED);
         GameplayScene.currentLevel = Settings.read("currentLevel",0);
         currentPlanet = Settings.read("currentPlanet","level1");
         Hangar.containersCount = Settings.read("containers",Hangar.containersCount);
         GameplayScene.aplyLevelSettings();
         instance.ship.load();
      }
      
      public static function saveModulesList(param1:String, param2:Array) : void
      {
         var _loc3_:String = "";
         for each(var _loc4_:Module in param2)
         {
            if(_loc3_)
            {
               _loc3_ += ";";
            }
            _loc3_ += _loc4_.name + "," + _loc4_.toX + "," + _loc4_.toY;
         }
         Settings.write(param1,_loc3_);
      }
      
      public static function loadModulesList(param1:String) : Array
      {
         var _loc4_:Array = null;
         var _loc5_:Module = null;
         var _loc2_:Array = [];
         var _loc3_:Array = (Settings.read(param1,"") as String).split(";");
         for each(var _loc6_:String in _loc3_)
         {
            if(_loc6_)
            {
               _loc4_ = _loc6_.split(",");
               _loc5_ = Lib.loadObject(_loc4_.shift());
               _loc5_.inX = parseInt(_loc4_.shift());
               _loc5_.inY = parseInt(_loc4_.shift());
               _loc2_.push(_loc5_);
            }
         }
         return _loc2_;
      }
      
      public static function containerOpen() : void
      {
         var _loc1_:Module = null;
         (currentScene as Hangar).contHelp.visible = false;
         containersCount = containersCount - 1;
         if(GameplayScene.currentLevel < 3)
         {
            _loc1_ = addModuleInitial("mod_unk1");
         }
         else if(GameplayScene.currentLevel < 6)
         {
            _loc1_ = addModuleInitial("mod_unk2");
         }
         else
         {
            _loc1_ = addModuleInitial("mod_unk3");
         }
         _loc1_.x = MButton.clickedButton.x_Global - _loc1_.parent.x;
         _loc1_.y = MButton.clickedButton.y_Global - _loc1_.parent.y;
         _loc1_.xSpeed = 27;
         _loc1_.ySpeed = 0;
         MButton.clickedButton.remove();
      }
      
      override public function onShow() : void
      {
         var _loc3_:int = 0;
         var _loc2_:MButton = null;
         var _loc4_:int = 0;
         MEngine.onDeactivateCallBack = onDeactivate;
         if(needAdShow)
         {
            Module.upgradedByVide = false;
            needAdShow = false;
            AdMobManager.showFulscreenAd(0,6,3);
         }
         instance = this;
         unlimMode = Settings.read("unlimMode",false);
         if(!unlimMode)
         {
            unlimMode = MapScene.getCurrentPlanet().tag > 8;
         }
         var _loc1_:Boolean = false;
         if(needLoading)
         {
            _loc1_ = true;
            needElectro = false;
            load();
            needLoading = false;
         }
         super.onShow();
         contHelp.visible = containersCount > 0;
         while(containersPlace.childrens.length > 0)
         {
            (containersPlace.childrens[0] as MDisplayObject).remove();
         }
         _loc3_ = 0;
         while(_loc3_ < containersCount)
         {
            _loc2_ = Lib.loadObject("contBtn") as MButton;
            _loc2_.x = _loc3_ * 4;
            _loc2_.y = _loc3_ * 4;
            containersPlace.addChild(_loc2_);
            _loc3_++;
         }
         if(port)
         {
            port.remove();
         }
         port = Lib.loadObject("port_" + portSize);
         addChildAt(port,1);
         shopBtn.getChildrenByName("alert").visible = Shop.shopNeedAlert();
         if(needElectro)
         {
            needElectro = false;
            ElectroWave.aply(1,40);
         }
         if(MapScene.getCurrentPlanet().isCompleted)
         {
            MStage.showItSceneNow("mapScreen");
         }
         if(!MapScene.getCurrentPlanet().g_boss)
         {
            _loc4_ = Settings.read("TRYNUM" + GameplayScene.currentLevel,0);
            if(_loc4_ >= 5)
            {
               Settings.write("TRYNUM" + GameplayScene.currentLevel,0);
               MStage.showItSceneNow("mapScreen");
            }
         }
         if(!_loc1_)
         {
            save();
         }
      }
      
      override public function onHide() : void
      {
         save();
         super.onHide();
      }
      
      override public function update() : void
      {
         super.update();
         launchHelp.visible = !dragHelp.visible && !Settings.read("LAUNCHHELPNEED",false);
      }
      
      public function launch() : void
      {
         needAdShow = true;
         Settings.write("LAUNCHHELPNEED",true);
         Sounder.snd(32);
         save();
         faderType = "launchFader";
         GameplayScene.startBattle();
         Soplo.off = false;
         var _loc1_:int = Settings.read("TRYNUM" + GameplayScene.currentLevel,0);
         _loc1_++;
         Settings.write("TRYNUM" + GameplayScene.currentLevel,_loc1_);
         if(_loc1_ >= 10)
         {
            AchievementButton.giveIt("RAM");
         }
         AchievementButton.giveIt("TEAPOT");
      }
   }
}

