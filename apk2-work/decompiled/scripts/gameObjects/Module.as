package gameObjects
{
   import engine.Lib;
   import engine.MDisplayObject;
   import engine.MMovieClip;
   import engine.MSprite;
   import engine.MStage;
   import engine.sound.Sounder;
   import engine.system.stepToR;
   import gameObjects.scenes.GameplayScene;
   import gameObjects.scenes.SceneBase;
   
   public class Module extends Unit
   {
      
      public static var upgradedByVide:Boolean = false;
      
      public static var dragTime:Boolean = true;
      
      public static var gameTime:Boolean = true;
      
      public static var disabled:Boolean;
      
      public var price:int;
      
      public var unlockPrice:int;
      
      public var fuel:int;
      
      public var capacity:int;
      
      public var canBeUpgraded:Boolean = false;
      
      protected var videoIcon:MDisplayObject;
      
      public var specialDesc:String;
      
      public var ship:Ship;
      
      public var distcache:Number;
      
      public var toX:Number;
      
      public var toY:Number;
      
      public var inX:int;
      
      public var inY:int;
      
      public var bar:MSprite;
      
      private var barShift:Number;
      
      private var barScale:Number;
      
      public function Module()
      {
         super();
         bounding = 25;
      }
      
      override public function destructor() : void
      {
         videoIcon = null;
      }
      
      override public function constructor() : void
      {
         toX = x;
         toY = y;
         super.constructor();
      }
      
      public function applyUpgrade() : void
      {
         damage = 2;
         specialDesc = "upgraded_desc";
      }
      
      public function landing() : void
      {
         constructor();
         disabled = false;
         barShift = 10 / currentHP;
         barScale = 5 / currentHP;
         onDamage(0);
      }
      
      public function onDisable() : void
      {
      }
      
      public function isPremium() : Boolean
      {
         return price < 0;
      }
      
      override public function update() : void
      {
         super.update();
         if(videoIcon)
         {
            videoIcon.visible = !upgradedByVide && MStage.currentScene is SceneBase;
         }
         if(dragTime)
         {
            xSpeed += (toX - x) / 13;
            ySpeed += (toY - y) / 13;
            xSpeed *= 0.7;
            ySpeed *= 0.7;
            if(visible_Global && alpha_Global >= 1)
            {
               SceneBase.aliveModulesForDrag.push(this);
            }
         }
         else
         {
            xSpeed += (toX - x) / 5;
            ySpeed += (toY - y) / 5;
            r = stepToR(r,0,0.01);
            rSpeed *= 0.9;
            xSpeed *= 0.7;
            ySpeed *= 0.7;
            if(gameTime)
            {
               if(currentHP > 0)
               {
                  if(!disabled)
                  {
                     updateLogic();
                  }
               }
            }
         }
      }
      
      public function updateLogic() : void
      {
      }
      
      override public function onDamage(param1:int) : void
      {
         super.onDamage(param1);
         if(bar)
         {
            bar.x = currentHP * barShift - 10;
            bar.scaleX = currentHP * barScale;
            bar.frame = bar.scaleX;
         }
      }
      
      override public function onDie() : void
      {
         var _loc2_:Number = NaN;
         var _loc1_:MMovieClip = null;
         Sounder.snd(33,0.5);
         while(childrens.length > 0)
         {
            (getChildrenAt(0) as MDisplayObject).remove();
         }
         GameplayScene.spawnExlpodeBig(x_Global,y_Global);
         GameplayScene.allFriends.splice(GameplayScene.allFriends.indexOf(this),1);
         animation = die_anim;
         animSpeed = 0;
         frame = Math.random() * 4;
         if(ship)
         {
            ship.recalcBounds();
            if(fuel > 0 && GameplayScene.fuel > 0)
            {
               _loc2_ = GameplayScene.fuel / (ship.getMaxFuel() + fuel);
               GameplayScene.fuel -= fuel * _loc2_;
               if(GameplayScene.fuel < 1)
               {
                  GameplayScene.fuel = 1;
               }
            }
         }
         if(fuel > 0)
         {
            _loc1_ = Lib.loadObject("fireShort") as MMovieClip;
            _loc1_.x = _loc1_.y = 0;
            addChild(_loc1_);
         }
      }
      
      public function distTo(param1:Module) : int
      {
         return (toX - param1.toX) * (toX - param1.toX) * 1.0001 + (toY - param1.toY) * (toY - param1.toY);
      }
   }
}

