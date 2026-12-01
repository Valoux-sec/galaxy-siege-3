package
{
   import engine.Lib;
   import engine.MSprite;
   import gameObjects.Bullet;
   import gameObjects.Module;
   import gameObjects.Ship;
   import gameObjects.scenes.GameplayScene;
   
   public class Unit extends MSprite
   {
      
      public static var enemies:Array = [];
      
      public static var friends:Array = [];
      
      public var target:Unit;
      
      public var currentHP:int;
      
      public var HP:int;
      
      protected var _damage:int;
      
      public var isEnemy:Boolean;
      
      public var delay:int;
      
      public var currentDelay:int;
      
      public var bulletsCount:int;
      
      public var currentBullet:int;
      
      public var range:int;
      
      public var bulletType:int;
      
      public var bulletName:String;
      
      public var bounds:int;
      
      public var level:int;
      
      public var isShooter:Boolean = false;
      
      public var size:Number;
      
      public function Unit()
      {
         super();
      }
      
      public static function setMaxDelayToAll() : void
      {
         for each(var _loc1_:Unit in friends)
         {
            _loc1_.currentDelay = 1000000;
         }
         for each(_loc1_ in enemies)
         {
            _loc1_.currentDelay = 1000000;
         }
      }
      
      public static function clear() : void
      {
         enemies.length = 0;
         friends.length = 0;
      }
      
      public static function findClosestModule(param1:Number, param2:Number) : Module
      {
         var _loc4_:* = null;
         var _loc3_:Module = null;
         var _loc5_:int = 0;
         var _loc7_:int = 0;
         var _loc8_:int = 100000000;
         for each(var _loc6_:Module in friends)
         {
            _loc5_ = _loc6_.x_Global - param1;
            _loc7_ = _loc6_.y_Global - param2;
            _loc5_ *= _loc5_;
            _loc5_ = _loc5_ + _loc7_ * _loc7_;
            if(_loc6_.controll > 0)
            {
               _loc5_ += 1000000;
            }
            if(_loc5_ < _loc8_)
            {
               _loc8_ = _loc5_;
               _loc3_ = _loc6_;
            }
         }
         return _loc3_;
      }
      
      public static function findRedirectionTarget(param1:Number, param2:Number) : Unit
      {
         var _loc4_:* = null;
         var _loc3_:Unit = null;
         var _loc5_:int = 0;
         var _loc7_:int = 0;
         var _loc8_:int = 10000;
         for each(var _loc6_:Unit in enemies)
         {
            _loc5_ = _loc6_.x_Global - param1;
            _loc7_ = _loc6_.y_Global - param2;
            _loc5_ *= _loc5_;
            _loc5_ = _loc5_ + _loc7_ * _loc7_;
            _loc5_ = Math.sqrt(_loc5_) - _loc6_.bounds;
            if(_loc5_ < _loc8_)
            {
               _loc8_ = _loc5_;
               _loc3_ = _loc6_;
            }
         }
         return _loc3_;
      }
      
      public function get damage() : int
      {
         return _damage;
      }
      
      public function set damage(param1:int) : void
      {
         _damage = param1;
      }
      
      override public function constructor() : void
      {
         bulletName = null;
         target = null;
      }
      
      public function init(param1:Boolean) : void
      {
         this.isEnemy = param1;
         currentHP = HP;
         currentDelay = delay / 4;
         currentBullet = bulletsCount;
         if(param1)
         {
            enemies.push(this);
         }
         else
         {
            friends.push(this);
         }
      }
      
      public function dispose() : void
      {
         var _loc1_:int = 0;
         if(isEnemy)
         {
            _loc1_ = enemies.indexOf(this);
            enemies.splice(_loc1_,1);
         }
         else
         {
            _loc1_ = friends.indexOf(this);
            if(_loc1_ >= 0)
            {
               friends.splice(_loc1_,1);
            }
         }
      }
      
      public function damageIt(param1:int, param2:Number, param3:Number) : void
      {
         var _loc4_:GameplayScene = GameplayScene;
         if(gameObjects.scenes.GameplayScene._gameIsEnded && !isEnemy)
         {
            return;
         }
         if(currentHP > 0)
         {
            if(!isEnemy && Ship.IMPROVE_SHIELD > 0)
            {
               if(param1 <= 1)
               {
                  if(Math.random() < 0.25)
                  {
                     return;
                  }
               }
               else
               {
                  param1 -= param1 / 4 * Ship.IMPROVE_SHIELD;
                  if(param1 < 1)
                  {
                     param1 = 1;
                  }
               }
            }
            tint = Math.min(1,param1 / 3);
            xSpeed += param2 / size;
            ySpeed += param3 / size;
            currentHP -= param1;
            if(currentHP <= 0)
            {
               dispose();
               onDie();
            }
         }
      }
      
      public function onDie() : void
      {
      }
      
      override public function update() : void
      {
         if(tint > 0)
         {
            tint -= 0.1;
            if(tint < 0)
            {
               tint = 0;
            }
         }
         if(currentDelay < -delay)
         {
            currentBullet = bulletsCount;
         }
         else
         {
            currentDelay = currentDelay - 1;
         }
         if(target && target.currentHP <= 0)
         {
            target = null;
         }
         updateLogic();
      }
      
      public function updateLogic() : void
      {
      }
      
      public function findClosestTarget() : void
      {
         var _loc1_:Array = null;
         var _loc2_:int = 0;
         var _loc4_:int = 0;
         var _loc5_:int = range;
         if(isEnemy)
         {
            _loc1_ = friends;
         }
         else
         {
            _loc1_ = enemies;
         }
         for each(var _loc3_:Unit in _loc1_)
         {
            _loc2_ = _loc3_.x_Global - x_Global;
            _loc4_ = _loc3_.y_Global - y_Global;
            _loc2_ *= _loc2_;
            _loc2_ += _loc4_ * _loc4_;
            _loc2_ = Math.sqrt(_loc2_) - _loc3_.bounds;
            if(_loc2_ < _loc5_)
            {
               _loc5_ = _loc2_;
               target = _loc3_;
            }
         }
      }
      
      public function findShooterTarget() : void
      {
         var _loc1_:Array = null;
         var _loc7_:Unit = null;
         var _loc3_:int = 0;
         var _loc5_:int = 0;
         var _loc6_:int = range;
         var _loc2_:int = range;
         if(isEnemy)
         {
            _loc1_ = friends;
         }
         else
         {
            _loc1_ = enemies;
         }
         for each(var _loc4_:Unit in _loc1_)
         {
            _loc3_ = _loc4_.x_Global - x_Global;
            _loc5_ = _loc4_.y_Global - y_Global;
            _loc3_ *= _loc3_;
            _loc3_ += _loc5_ * _loc5_;
            _loc3_ = Math.sqrt(_loc3_) - _loc4_.bounds;
            if(_loc4_.isShooter)
            {
               if(_loc3_ < _loc2_)
               {
                  _loc2_ = _loc3_;
                  _loc7_ = _loc4_;
               }
            }
            else if(_loc3_ < _loc6_)
            {
               _loc6_ = _loc3_;
               target = _loc4_;
            }
         }
         if(_loc7_)
         {
            target = _loc7_;
         }
      }
      
      public function findBiggestTarget() : void
      {
         var _loc1_:Array = null;
         var _loc7_:* = null;
         var _loc3_:int = 0;
         var _loc5_:int = 0;
         var _loc6_:int = range;
         var _loc2_:int = 0;
         if(isEnemy)
         {
            _loc1_ = friends;
         }
         else
         {
            _loc1_ = enemies;
         }
         for each(var _loc4_:Unit in _loc1_)
         {
            _loc3_ = _loc4_.x_Global - x_Global;
            _loc5_ = _loc4_.y_Global - y_Global;
            _loc3_ *= _loc3_;
            _loc3_ += _loc5_ * _loc5_;
            _loc3_ = Math.sqrt(_loc3_) - _loc4_.bounds;
            if(_loc4_.bounds > _loc2_ && _loc3_ <= range)
            {
               _loc2_ = _loc4_.bounds;
               target = _loc4_;
            }
            else if(_loc4_.bounds == _loc2_ && _loc3_ < _loc6_)
            {
               _loc6_ = _loc3_;
               target = _loc4_;
            }
         }
      }
      
      public function targetIsClosestThat(param1:Number) : Boolean
      {
         var _loc2_:Number = NaN;
         var _loc3_:Number = NaN;
         if(target)
         {
            _loc2_ = target.x_Global - x_Global;
            _loc3_ = target.y_Global - y_Global;
            _loc2_ *= _loc2_;
            _loc2_ += _loc3_ * _loc3_;
            return _loc2_ <= param1 * param1;
         }
         return false;
      }
      
      public function angleToTarget() : Number
      {
         return angleTo(target.x_Global,target.y_Global);
      }
      
      public function angleTo(param1:Number, param2:Number) : Number
      {
         var _loc3_:Number = Math.atan2(param2 - y_Global,param1 - x_Global);
         _loc3_ -= r_Global;
         if(_loc3_ > 3.141592653589793)
         {
            _loc3_ -= 6.283185307179586;
         }
         else if(_loc3_ < -3.141592653589793)
         {
            _loc3_ += 6.283185307179586;
         }
         return _loc3_;
      }
      
      public function shoot(param1:Number, param2:Number, param3:Number) : void
      {
         var _loc4_:Bullet = null;
         currentBullet = currentBullet - 1;
         if(currentBullet <= 0)
         {
            currentDelay = Math.max(delay,10);
            currentBullet = bulletsCount;
         }
         else
         {
            currentDelay = 10;
         }
         if(!isEnemy)
         {
            currentDelay -= currentDelay / 4 * Ship.IMPROVE_FIRERATE;
         }
         if(bulletName)
         {
            _loc4_ = Lib.loadObject(bulletName);
            _loc4_.damage = damage;
            _loc4_.init(param1,param2,param3,level);
            _loc4_.module = this;
         }
         else
         {
            _loc4_ = Lib.loadObject("bullet");
            _loc4_.damage = damage;
            _loc4_.init(param1,param2,param3,bulletType);
         }
         _loc4_.target = target;
      }
   }
}

