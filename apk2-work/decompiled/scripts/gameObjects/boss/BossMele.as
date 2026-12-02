package gameObjects.boss
{
   import engine.sound.Sounder;
   import flash.geom.Point;
   import gameObjects.Shield;
   import gameObjects.Unit;
   import gameObjects.scenes.GameplayScene;
   
   public class BossMele extends BossDetail
   {
      
      private static var prevX:Number;
      
      private static var prevY:Number;
      
      private static var delay:int;
      
      private static var p:Point = new Point();
      
      public var damage:int;
      
      public function BossMele()
      {
         super();
      }
      
      override public function constructor() : void
      {
         super.constructor();
         delay = 0;
         x_Global = 0;
         y_Global = 0;
         prevX = x_Global;
         prevY = y_Global;
      }
      
      override public function update() : void
      {
         super.update();
         delay = delay - 1;
         if(owner && owner.currentHP > 1)
         {
            if(delay <= 0 && !Unit.teleportationTime)
            {
               for each(var _loc1_:Unit in GameplayScene.allFriends)
               {
                  if(_loc1_.tint == 0)
                  {
                     if((_loc1_.x_Global - x_Global) * (_loc1_.x_Global - x_Global) + (_loc1_.y_Global - y_Global) * (_loc1_.y_Global - y_Global) <= _loc1_.boundingR)
                     {
                        Shield.damageX = x_Global;
                        Shield.damageY = y_Global;
                        _loc1_.onDamage(damage);
                        p.x = x_Global - prevX;
                        p.y = y_Global - prevY;
                        p.normalize(6);
                        _loc1_.xSpeed = p.x;
                        _loc1_.ySpeed = p.y;
                        _loc1_.r = Math.random() * 0.8 - 0.4;
                        GameplayScene.spawnMeleScratch(x_Global,y_Global);
                        Sounder.snd(55 + Math.random() * 3);
                        delay = 4;
                        break;
                     }
                  }
               }
            }
         }
         prevX = x_Global;
         prevY = y_Global;
      }
   }
}

