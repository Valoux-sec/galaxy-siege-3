package gameObjects
{
   import engine.Lib;
   import engine.MMovieClip;
   import engine.MSprite;
   import flash.geom.Point;
   import gameObjects.scenes.GameplayScene;
   
   public class Bullet extends MSprite
   {
      
      private static var p:Point = new Point();
      
      public var target:Unit;
      
      public var speed:Number;
      
      public var damage:int;
      
      public var module:Unit;
      
      public function Bullet()
      {
         super();
      }
      
      public function init(param1:Number, param2:Number, param3:Number, param4:int) : void
      {
         x = param1 - GameplayScene.mainLayer.x;
         y = param2 - GameplayScene.mainLayer.y;
         x_Global = param1;
         y_Global = param2;
         r = param3;
         speed = 5;
         frame = param4;
         xSpeed = Math.cos(param3) * speed;
         ySpeed = Math.sin(param3) * speed;
         scale = 0.2 + Math.sqrt(damage) * 0.4;
         GameplayScene.mainLayer.addChild(this);
         if(param4 == 1)
         {
            scaleX *= 4;
            speed *= 2;
            xSpeed *= 2;
            ySpeed *= 2;
            x += xSpeed * 3;
            y += ySpeed * 3;
         }
      }
      
      override public function constructor() : void
      {
         y_Global = -100000;
         x_Global = -100000;
      }
      
      override public function update() : void
      {
         var _loc1_:MMovieClip = null;
         if(target)
         {
            if(target.currentHP > 0)
            {
               p.x = target.x_Global - x_Global;
               p.y = target.y_Global - y_Global;
               if(p.x * p.x + p.y * p.y < target.bounds * target.bounds)
               {
                  Module.attacker = this;
                  target.damageIt(damage,xSpeed / 3,ySpeed / 3);
                  _loc1_ = Lib.loadObject("bulletB") as MMovieClip;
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
                  _loc1_.frame = frame;
                  _loc1_.scale = scale;
                  _loc1_.r = Math.random() * 6.283185307179586;
                  _loc1_.xSpeed = xSpeed / 2;
                  _loc1_.ySpeed = ySpeed / 2;
                  GameplayScene.addToBulletsLayer(_loc1_);
                  remove();
                  return;
               }
               p.normalize(speed);
               xSpeed = p.x;
               ySpeed = p.y;
            }
            else
            {
               target = null;
            }
         }
         else
         {
            alpha -= 0.1;
            if(alpha <= 0)
            {
               remove();
            }
         }
      }
   }
}

