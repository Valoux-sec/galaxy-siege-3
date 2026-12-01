package gameObjects
{
   import engine.MSprite;
   import gameObjects.scenes.GameplayScene;
   
   public class Taker extends MSprite
   {
      
      private static var SPEED:Number = 1.9;
      
      private static var tl:MSprite;
      
      public var module:Module;
      
      protected var target:Resource;
      
      public var baseX:Number;
      
      public var baseY:Number;
      
      private var taked:Boolean;
      
      public var l:MSprite;
      
      public var takersCount:int;
      
      private var currentDelay:int;
      
      public function Taker()
      {
         super();
      }
      
      override public function constructor() : void
      {
         currentDelay = 10;
         taked = false;
         target = null;
         if(l)
         {
            l.visible = false;
         }
      }
      
      override public function update() : void
      {
         var _loc1_:Number = NaN;
         var _loc2_:Number = NaN;
         if(Module.dragTime)
         {
            return;
         }
         if(module.currentHP <= 0)
         {
            if(target)
            {
               target.addtolist();
               GameplayScene.addToBulletsLayer(target);
            }
            GameplayScene.spawnExplode("exp_a_s",x_Global,y_Global);
            if(l)
            {
               l.remove();
            }
            remove();
            return;
         }
         var _loc3_:GameplayScene;
         if(!target && ((_loc3_ = GameplayScene,!gameObjects.scenes.GameplayScene._gameIsEnded)))
         {
            if(currentDelay <= 0)
            {
               visible = true;
               x = module.x + baseX;
               y = module.y + baseY;
               frame = 2;
               target = Resource.getClosest(x_Global,y_Global,module.range);
               if(target)
               {
                  if(l)
                  {
                     tl = l;
                     parent.addChild(l);
                     l = tl;
                     l.visible = true;
                  }
                  else if(takersCount > 0)
                  {
                     parent.addChild(this);
                  }
                  frame = 0;
               }
               currentDelay = 15;
            }
            else
            {
               currentDelay = currentDelay - 1;
            }
         }
         if(target)
         {
            if(taked)
            {
               if(currentDelay > 0)
               {
                  currentDelay = currentDelay - 1;
               }
               else if(Math.abs(y_Global - module.y_Global) < 8 && Math.abs(x_Global - module.x_Global) < 8)
               {
                  if(onTake(target))
                  {
                     return;
                  }
                  target = null;
                  visible = false;
                  taked = false;
                  r = module.r;
                  xSpeed = 0;
                  ySpeed = 0;
                  currentDelay = module.delay;
               }
               else
               {
                  goBackProcess();
               }
            }
            else
            {
               _loc1_ = target.x_Global - x_Global;
               _loc2_ = target.y_Global - y_Global;
               if(Math.abs(_loc1_) < 13 && Math.abs(_loc2_) < 13)
               {
                  frame = 1;
                  taked = true;
                  addChild(target);
                  target.x = 15;
                  target.y = 0;
                  target.moving = false;
                  target.xSpeed = 0;
                  target.ySpeed = 0;
                  target.rSpeed = 0;
                  target.r -= r_Global;
                  target.r += Math.random() - 0.5;
               }
               else
               {
                  goOnProcess();
               }
            }
         }
         if(l)
         {
            if(l.visible)
            {
               l.x = (module.x + x) / 2;
               l.y = (module.y + y) / 2;
               _loc1_ = x - module.x;
               _loc2_ = y - module.y;
               l.scaleX = Math.sqrt(_loc1_ * _loc1_ + _loc2_ * _loc2_) / 8;
               l.r = r;
            }
         }
      }
      
      public function goBackProcess() : void
      {
         r = Math.atan2(y - module.y,x - module.x);
         x -= Math.cos(r) * SPEED;
         y -= Math.sin(r) * SPEED;
      }
      
      public function goOnProcess() : void
      {
         var _loc1_:Number = target.x_Global - x_Global;
         var _loc2_:Number = target.y_Global - y_Global;
         var _loc3_:Number = Math.atan2(_loc2_,_loc1_);
         _loc3_ -= parent.r_Global;
         r = Math.atan2(y - module.y,x - module.x);
         x += Math.cos(_loc3_) * SPEED;
         y += Math.sin(_loc3_) * SPEED;
      }
      
      public function onTake(param1:Resource) : Boolean
      {
         GameplayScene.spawnExplode("circle",x_Global,y_Global);
         if(l)
         {
            l.visible = false;
         }
         if(param1.onTake())
         {
            if(module.loadResource(param1.name,takersCount))
            {
               remove();
               return true;
            }
         }
         param1.remove();
         return false;
      }
   }
}

