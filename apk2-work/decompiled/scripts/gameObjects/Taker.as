package gameObjects
{
   import engine.MDisplayObject;
   import engine.MSprite;
   import engine.achievements.AchievementButton;
   import engine.sound.Sounder;
   import flash.geom.Point;
   import gameObjects.scenes.GameplayScene;
   import gameObjects.scenes.Hangar;
   
   public class Taker extends Module
   {
      
      private static var p:Point = new Point();
      
      public var dron1:DronTaker;
      
      public var dron2:DronTaker;
      
      public var l:MSprite;
      
      public var fill:int;
      
      public var iron:int;
      
      public var stars:int;
      
      private var inited:Boolean;
      
      public function Taker()
      {
         super();
      }
      
      public function resTake(param1:Resource) : void
      {
         fill = fill + 1;
         Sounder.snd(38);
         if(param1.type == 0)
         {
            iron = iron + 1;
            Hangar.iron++;
            AchievementButton.giveIt("IRON500");
            AchievementButton.giveIt("IRON1000");
            if(param1.spawnDist > -0.5)
            {
               GameplayScene.levelIrons--;
            }
            GameplayScene.instance.updateIronCounter();
         }
         else if(param1.type == 1)
         {
            stars = stars + 1;
            Hangar.stars++;
            if(param1.spawnDist > -0.5)
            {
               GameplayScene.levelStars--;
            }
            GameplayScene.instance.updateStarsCounter();
         }
         param1.onTake();
         GameplayScene.spawnRing(param1.x,param1.y);
         param1.remove();
      }
      
      override public function landing() : void
      {
         super.landing();
         initDrones();
         animation = 42;
      }
      
      private function initDrones() : void
      {
         fill = 0;
         iron = 0;
         stars = 0;
         if(dron1)
         {
            dron1.parentModule = this;
         }
         if(dron2)
         {
            dron2.xShift = 12;
            dron1.xShift = -12;
            dron2.parentModule = this;
         }
         inited = false;
      }
      
      override public function updateLogic() : void
      {
         var _loc1_:MSprite = null;
         if(!inited)
         {
            inited = true;
            if(l)
            {
               _loc1_ = l;
               GameplayScene.drones.addChild(l);
               _loc1_.recalcGlobals();
               l = _loc1_;
            }
            if(dron1)
            {
               _loc1_ = dron1;
               GameplayScene.drones.addChild(dron1);
               _loc1_.recalcGlobals();
               dron1 = _loc1_ as DronTaker;
            }
            if(dron2)
            {
               _loc1_ = dron2;
               GameplayScene.drones.addChild(dron2);
               _loc1_.recalcGlobals();
               dron2 = _loc1_ as DronTaker;
            }
         }
         if(l && !isNaN(y_Global))
         {
            l.alpha = alpha;
            l.x = (x_Global + dron1.x) / 2;
            l.y = (y_Global + dron1.y) / 2;
            p.x = dron1.x_Global - x_Global;
            p.y = dron1.y_Global - y_Global;
            l.scaleX = p.length / 8;
            l.r = Math.atan2(p.y,p.x);
         }
         if(fill >= capacity)
         {
            if(animation != 42)
            {
               releaseDrones();
               animation = 42;
            }
            return;
         }
         animation = 43;
         if(dron1)
         {
            dron1.updateTaker();
            dron1.alpha = alpha;
         }
         if(dron2)
         {
            dron2.updateTaker();
            dron2.alpha = alpha;
         }
      }
      
      override public function constructor() : void
      {
         super.constructor();
         initDrones();
      }
      
      override public function destructor() : void
      {
         super.destructor();
         l = null;
         dron1 = null;
         dron2 = null;
      }
      
      private function attachGlobalToLocal(param1:MDisplayObject) : void
      {
         globalToLocal(param1.x_Global,param1.y_Global,p);
         param1.x = p.x;
         param1.y = p.y;
         param1.r = param1.r_Global - r_Global;
         addChild(param1);
      }
      
      override public function onDisable() : void
      {
         if(l)
         {
            attachGlobalToLocal(l);
            if(dron1)
            {
               attachGlobalToLocal(dron1);
            }
         }
         if(dron1)
         {
            dron1.frame = 0;
         }
         if(dron2)
         {
            dron2.frame = 0;
         }
      }
      
      override public function onDie() : void
      {
         var _loc1_:Resource = null;
         super.onDie();
         Hangar.stars -= stars;
         Hangar.iron -= iron;
         GameplayScene.levelIrons += iron;
         GameplayScene.levelStars += stars;
         GameplayScene.instance.updateIronCounter();
         GameplayScene.instance.updateStarsCounter();
         while(stars > 0)
         {
            _loc1_ = GameplayScene.spawnResource("res_star",x_Global,y_Global);
            _loc1_.xSpeed = -1 + Math.random() * 2;
            _loc1_.ySpeed = -1 + Math.random() * 2;
            _loc1_.spawnDist = GameplayScene.currentDistance - _loc1_.y_Global;
            stars = stars - 1;
         }
         while(iron > 0)
         {
            _loc1_ = GameplayScene.spawnResource("res_iron",x_Global,y_Global);
            _loc1_.xSpeed = -1 + Math.random() * 2;
            _loc1_.ySpeed = -1 + Math.random() * 2;
            _loc1_.spawnDist = GameplayScene.currentDistance - _loc1_.y_Global;
            iron = iron - 1;
         }
         if(dron1)
         {
            GameplayScene.spawnExlpodeMid(dron1.x,dron1.y);
         }
         if(dron2)
         {
            GameplayScene.spawnExlpodeMid(dron2.x,dron2.y);
         }
         releaseDrones();
      }
      
      public function releaseDrones() : void
      {
         if(dron1)
         {
            dron1.remove();
         }
         if(dron2)
         {
            dron2.remove();
         }
         if(l)
         {
            l.remove();
         }
         dron1 = null;
         dron2 = null;
         l = null;
      }
      
      public function getClosestRes() : Resource
      {
         var _loc1_:Resource = null;
         var _loc3_:int = 0;
         var _loc2_:Array = GameplayScene.resources.childrens;
         var _loc6_:int = quadRange;
         var _loc4_:int = 0;
         for each(var _loc5_:Resource in _loc2_)
         {
            if(!_loc5_.underAttack)
            {
               _loc3_ = x_Global - _loc5_.x_Global;
               _loc3_ *= _loc3_;
               _loc3_ += (y_Global - _loc5_.y_Global) * (y_Global - _loc5_.y_Global);
               if(_loc3_ <= _loc6_ && _loc4_ <= _loc5_.priority || _loc4_ < _loc5_.priority && _loc3_ < quadRange)
               {
                  _loc4_ = _loc5_.priority;
                  _loc6_ = _loc3_;
                  _loc1_ = _loc5_;
               }
            }
         }
         return _loc1_;
      }
   }
}

