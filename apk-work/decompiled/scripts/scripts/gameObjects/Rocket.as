package gameObjects
{
   import engine.Lib;
   import engine.MMovieClip;
   import engine.sound.Sounder;
   import engine.system.stepTo;
   import gameObjects.scenes.GameplayScene;
   
   public class Rocket extends Bullet
   {
      
      public var level:int;
      
      public var redirects:int;
      
      public function Rocket()
      {
         super();
      }
      
      override public function init(param1:Number, param2:Number, param3:Number, param4:int) : void
      {
         x = param1 - GameplayScene.mainLayer.x;
         y = param2 - GameplayScene.mainLayer.y;
         r = param3;
         redirects = 4;
         speed = 5;
         xSpeed = Math.sin(param3) * speed / 2;
         ySpeed = Math.cos(param3) * speed / 2;
         level = (param4 - 1) * 2;
         frame = level + 1;
         GameplayScene.mainLayer.addChild(this);
      }
      
      override public function update() : void
      {
         var _loc2_:Number = NaN;
         var _loc3_:Number = NaN;
         var _loc1_:MMovieClip = null;
         if(target)
         {
            if(target.currentHP > 0)
            {
               r = Math.atan2(target.y_Global - y_Global,target.x_Global - x_Global);
               xSpeed = stepTo(xSpeed,cos_Global * 8,0.2);
               ySpeed = stepTo(ySpeed,sin_Global * 8,0.2);
               _loc2_ = target.x_Global - x_Global;
               _loc3_ = target.y_Global - y_Global;
               if(_loc2_ * _loc2_ + _loc3_ * _loc3_ < target.bounds * target.bounds)
               {
                  target.damageIt(damage,xSpeed,ySpeed);
                  GameplayScene.tryas(damage / 3);
                  Sounder.snd(43 + Math.random() * 1.9999,Math.min(0.7,0.3 + module.damage / 10));
                  _loc1_ = Lib.loadObject("exp_s") as MMovieClip;
                  _loc1_.x = x_Global;
                  _loc1_.y = y_Global;
                  if(Math.random() > 0.5)
                  {
                     _loc1_.scaleX = -_loc1_.scaleX;
                  }
                  if(Math.random() > 0.5)
                  {
                     _loc1_.scaleY = -_loc1_.scaleY;
                  }
                  _loc1_.scale = 1 + level / 10;
                  _loc1_.r = Math.random() * 6.283185307179586;
                  _loc1_.xSpeed = xSpeed / 2;
                  _loc1_.ySpeed = ySpeed / 2;
                  GameplayScene.addToBulletsLayer(_loc1_);
                  remove();
                  return;
               }
            }
            else
            {
               redirects = redirects - 1;
               target = null;
               if(redirects > 0)
               {
                  module.findBiggestTarget();
                  target = Unit.findRedirectionTarget(x_Global,y_Global);
               }
               if(!target)
               {
                  rSpeed = -0.13;
               }
            }
         }
         else
         {
            xSpeed *= 0.97;
            ySpeed *= 0.97;
            scale -= 0.008;
            alpha -= 0.01;
            if(alpha <= 0)
            {
               remove();
            }
         }
      }
   }
}

