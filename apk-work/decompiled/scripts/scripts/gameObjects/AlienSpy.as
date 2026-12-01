package gameObjects
{
   import engine.MMovieClip;
   import engine.MSprite;
   import engine.sound.Sounder;
   import flash.geom.Point;
   import gameObjects.scenes.GameplayScene;
   
   public class AlienSpy extends Unit
   {
      
      private static var p:Point = new Point();
      
      private var phase:int;
      
      public var head:MMovieClip;
      
      public function AlienSpy()
      {
         super();
      }
      
      override public function constructor() : void
      {
         HP = 5 + GameplayScene.getCurrentLevelNum() / 2;
         currentHP = HP;
         super.constructor();
         phase = 0;
         target = null;
         y_Global = 0;
      }
      
      override public function updateLogic() : void
      {
         var _loc1_:Unit = null;
         var _loc2_:int = 0;
         var _loc4_:int = 0;
         var _loc3_:int = 0;
         if(Alien.loseControll)
         {
            xSpeed *= 0.96;
            ySpeed *= 0.96;
            scale += 0.003 + Math.random() * -0.0028;
            if(scale > 1.15)
            {
               damageIt(currentHP,0,0);
            }
            return;
         }
         if(currentHP > 0)
         {
            if(phase == 0)
            {
               if(y_Global < 0)
               {
                  return;
               }
               if(y_Global > 500)
               {
                  remove();
                  return;
               }
               if((GameplayScene.time & 0x0F) == 6)
               {
                  _loc1_ = Unit.findClosestModule(x_Global,y_Global);
                  if(_loc1_)
                  {
                     _loc2_ = _loc1_.x_Global - x_Global;
                     _loc4_ = _loc1_.y_Global - y_Global;
                     if(_loc2_ * _loc2_ + _loc4_ * _loc4_ <= 80000)
                     {
                        takeThisTarget(_loc1_);
                     }
                  }
               }
            }
            if(phase == 1)
            {
               p.x = target.x_Global - x_Global;
               p.y = target.y_Global - y_Global;
               if(p.length <= 40)
               {
                  Sounder.snd(35 + Math.random() * 1.9999999999);
                  phase = 2;
                  animation = 187;
                  x = 0;
                  y = 0;
                  target.xSpeed = xSpeed / 2;
                  target.ySpeed = ySpeed / 2;
                  r = 0;
                  xSpeed = 0;
                  ySpeed = 0;
                  target.addChild(this);
                  target.parent.addChild(target);
                  target.delay += 200;
               }
               else
               {
                  p.normalize(8);
                  xSpeed = p.x;
                  ySpeed = p.y;
                  r = Math.atan2(p.y,p.x);
               }
            }
            if(phase == 2)
            {
               if(Math.random() > 0.975)
               {
                  _loc3_ = Math.max(1,Math.min(20,target.HP / 6));
                  if(target.currentHP <= _loc3_)
                  {
                     remove();
                  }
                  target.damageIt(_loc3_,Math.random() * 8 - 4,Math.random() * 8 - 4);
               }
               scale = 1 - Math.random() * Math.min(target.tint,0.2);
            }
         }
      }
      
      override public function damageIt(param1:int, param2:Number, param3:Number) : void
      {
         super.damageIt(param1,param2,param3);
         if(phase == 0)
         {
            takeThisTarget(Unit.findClosestModule(x_Global,y_Global));
         }
      }
      
      private function takeThisTarget(param1:Unit) : void
      {
         visible = true;
         head.remove();
         phase = 1;
         target = param1;
         animation = 186;
         Sounder.snd(59,0.5);
      }
      
      override public function onDie() : void
      {
         var _loc1_:MSprite = GameplayScene.spawnExplode("exp_a_b",x_Global,y_Global) as MSprite;
         _loc1_.xSpeed = xSpeed / 2;
         _loc1_.ySpeed = ySpeed / 2;
         _loc1_ = GameplayScene.spawnExplode("exp_a_b",x_Global + cos_Global,y_Global + sin_Global) as MSprite;
         _loc1_.xSpeed = xSpeed / 2;
         _loc1_.ySpeed = ySpeed / 2;
         _loc1_ = GameplayScene.spawnExplode("exp_a_b",x_Global - cos_Global,y_Global - sin_Global) as MSprite;
         _loc1_.xSpeed = xSpeed / 2;
         _loc1_.ySpeed = ySpeed / 2;
         Sounder.snd(48,0.7);
      }
   }
}

