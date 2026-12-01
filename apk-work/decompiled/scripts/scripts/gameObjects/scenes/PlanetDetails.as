package gameObjects.scenes
{
   import engine.Lib;
   import engine.MDisplayObjectContainer;
   import engine.MMovieClip;
   import engine.MScene;
   import engine.MTextField;
   import engine.system.MLocale;
   import gameObjects.Alien;
   import gameObjects.Background;
   import gameObjects.Gun;
   import gameObjects.Module;
   
   public class PlanetDetails extends MScene
   {
      
      public static var lX:int;
      
      public static var lY:int;
      
      private static var SEED:int;
      
      private static var LEVEL:int;
      
      public var desc1:MDisplayObjectContainer;
      
      public var desc2:MDisplayObjectContainer;
      
      public var desc3:MDisplayObjectContainer;
      
      public var aust1:MDisplayObjectContainer;
      
      public var aust2:MDisplayObjectContainer;
      
      public var enginer1:MDisplayObjectContainer;
      
      public var enginer2:MDisplayObjectContainer;
      
      public var littles:MDisplayObjectContainer;
      
      public var mids:MDisplayObjectContainer;
      
      public var bg:Background;
      
      public var title:MTextField;
      
      public var danger:MTextField;
      
      public var desc:MTextField;
      
      private var bc:MMovieClip;
      
      private var curDescCont:int;
      
      public function PlanetDetails()
      {
         super();
      }
      
      override public function onShow() : void
      {
         var _loc1_:Alien = null;
         SEED = GameplayScene.xyToSeed(lX,lY);
         LEVEL = GameplayScene.xyToLevelNum(lX,lY);
         Galaxy.recreateFriendsColors();
         Module.ship = null;
         Gun.lockAll = true;
         Galaxy.isGrayScale = true;
         bg.seed(SEED);
         Galaxy.generate(lX,lY,true);
         Galaxy.isGrayScale = false;
         enginer1.visible = Galaxy.enginersCount >= 2;
         enginer2.visible = Galaxy.enginersCount >= 1;
         aust1.visible = Galaxy.pilotsCount >= 2;
         aust2.visible = Galaxy.pilotsCount >= 1;
         title.setText(Galaxy.name);
         desc.setText(MLocale.g("ARHVIDEON") + " mov_" + SEED.toString(16) + ".avi");
         bc = getChildrenByName("bc") as MMovieClip;
         bc = bc.getChildrenByName("bc") as MMovieClip;
         while(bc.childrens.length > 0)
         {
            bc.getChildrenAt(0).remove();
         }
         littles.visible = Galaxy.smallPresent;
         mids.visible = Galaxy.midPresent;
         if(Galaxy.bigPresent)
         {
            _loc1_ = Lib.loadObject("alien_B") as Alien;
            while(_loc1_.childrens.length > 0)
            {
               bc.addChild(_loc1_.childrens[0]);
            }
            _loc1_.remove();
         }
         danger.setText(MLocale.g("DANGERLEVEL") + " " + LEVEL);
         desc1.visible = false;
         desc2.visible = false;
         desc3.visible = false;
         curDescCont = 1;
         descAlien(Alien.settingsSmall,Galaxy.smallPresent,"ALIEN_S");
         descAlien(Alien.settingsMiddle,Galaxy.midPresent,"ALIEN_M");
         descAlien(Alien.settingsBig,Galaxy.bigPresent,"ALIEN_B");
      }
      
      private function descAlien(param1:AlienSettings, param2:Boolean, param3:String) : void
      {
         var _loc4_:MDisplayObjectContainer = null;
         var _loc5_:MTextField = null;
         if(param2)
         {
            _loc4_ = getChildrenByName("desc" + curDescCont) as MDisplayObjectContainer;
            _loc4_.visible = true;
            _loc5_ = _loc4_.getChildrenByName("t") as MTextField;
            _loc5_.setText(MLocale.g(param3));
            _loc5_ = _loc4_.getChildrenByName("h") as MTextField;
            _loc5_.setText(MLocale.g("HEALTH") + " " + param1.HP);
            _loc5_ = _loc4_.getChildrenByName("d") as MTextField;
            _loc5_.setText(MLocale.g("DAMAGE") + " " + param1.damage);
            _loc5_ = _loc4_.getChildrenByName("a") as MTextField;
            if(param1.isShoot)
            {
               _loc5_.setText(MLocale.g("SHOOTER"));
            }
            else if(param1.isCamicadze)
            {
               _loc5_.setText(MLocale.g("KAMIKADZE"));
            }
            else
            {
               _loc5_.setText(MLocale.g("MELE"));
            }
            curDescCont = curDescCont + 1;
         }
      }
   }
}

