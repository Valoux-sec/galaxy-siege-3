package gameObjects.boss
{
   import engine.MFillSprite;
   import engine.MSprite;
   import engine.sound.Sounder;
   import engine.system.stepTo;
   import flash.geom.Point;
   import gameObjects.Shield;
   import gameObjects.Unit;
   import gameObjects.scenes.GameplayScene;
   
   public class BossRay extends BossDetail
   {
      
      private static var p:Point = new Point();
      
      public var damage:int;
      
      public var delayTime:int;
      
      public var fireTime:int;
      
      public var e:MSprite;
      
      public var l:MFillSprite;
      
      private var isFireTime:Boolean;
      
      private var delay:int;
      
      public function BossRay()
      {
         super();
      }
      
      override public function constructor() : void
      {
         super.constructor();
         e.visible = false;
         l.alpha = 0;
         isFireTime = false;
         delay = delayTime;
      }
      
      override public function update() : void
      {
         var _loc2_:Number = NaN;
         var _loc5_:Number = NaN;
         var _loc3_:Number = NaN;
         var _loc6_:Number = NaN;
         var _loc8_:Number = NaN;
         var _loc1_:Boolean = false;
         var _loc7_:int = 0;
         delay = delay - 1;
         if(isFireTime && owner.currentHP > 1)
         {
            if(delay <= 0)
            {
               e.visible = false;
               isFireTime = false;
               delay = delayTime;
            }
            if((delay & 0x1F) == 2)
            {
               Sounder.snd(54);
            }
            _loc2_ = x_Global;
            _loc5_ = y_Global;
            _loc3_ = cos_Global * 20;
            _loc6_ = sin_Global * 20;
            _loc8_ = 0;
            _loc1_ = true;
            _loc7_ = 0;
            while(_loc7_ < 25 && _loc1_)
            {
               _loc8_ += 20;
               _loc2_ += _loc3_;
               _loc5_ += _loc6_;
               for each(var _loc4_:Unit in GameplayScene.allFriends)
               {
                  if((_loc4_.x_Global - _loc2_) * (_loc4_.x_Global - _loc2_) + (_loc4_.y_Global - _loc5_) * (_loc4_.y_Global - _loc5_) <= _loc4_.boundingR)
                  {
                     if((delay & 3) == 0)
                     {
                        Shield.damageX = x_Global;
                        Shield.damageY = y_Global;
                        _loc4_.onDamage(damage);
                        _loc4_.xSpeed += cos_Global * 3;
                        _loc4_.ySpeed += sin_Global * 3;
                        _loc4_.r = Math.random() * 0.4 - 0.2;
                     }
                     _loc1_ = false;
                     break;
                  }
               }
               _loc7_++;
            }
            e.scaleY = -e.scaleY;
            if(_loc1_)
            {
               _loc8_ = 700;
            }
            l.scaleX = _loc8_ / 64;
            l.x_repeat = l.scaleX;
            l.x = _loc8_ / 2;
            e.x = _loc8_;
         }
         else
         {
            l.alpha = stepTo(l.alpha,0,0.1);
            e.visible = false;
            if(delay <= 0)
            {
               l.alpha = 1;
               e.visible = true;
               isFireTime = true;
               delay = fireTime;
            }
         }
         if(owner.currentHP <= 0)
         {
            remove();
         }
      }
   }
}

