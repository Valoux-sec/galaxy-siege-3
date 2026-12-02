package gameObjects.boss
{
   import engine.Lib;
   import engine.MDisplayObject;
   import gameObjects.Bullet;
   import gameObjects.Enemy;
   import gameObjects.Resource;
   import gameObjects.Rocket;
   import gameObjects.Unit;
   import gameObjects.scenes.GameplayScene;
   
   public class BossGun extends BossDetail
   {
      
      public var bullet:String;
      
      public var range:int;
      
      public var damage:int;
      
      public var firerate:int;
      
      private var quadRange:Number;
      
      private var delay:int;
      
      private var target:Unit;
      
      private var rockPhase:Number = -4;
      
      public function BossGun()
      {
         super();
      }
      
      override public function constructor() : void
      {
         super.constructor();
         target = null;
         delay = 0;
         quadRange = range * range;
      }
      
      override public function update() : void
      {
         var _loc4_:MDisplayObject = null;
         var _loc1_:Bullet = null;
         var _loc3_:Rocket = null;
         var _loc2_:Enemy = null;
         delay = delay + 1;
         if(delay == 20)
         {
            frame = 0;
         }
         if(target && owner.currentHP > 1)
         {
            if(target.currentHP <= 0)
            {
               target = null;
            }
            else if(delay > firerate)
            {
               delay = 0;
               frame = 1;
               _loc4_ = Lib.loadObject(bullet);
               if(_loc4_ is Bullet)
               {
                  _loc1_ = _loc4_ as Bullet;
                  _loc1_.init(x_Global + cos_Global * 13,y_Global + sin_Global * 13,target,damage);
               }
               else if(_loc4_ is Rocket)
               {
                  _loc3_ = _loc4_ as Rocket;
                  _loc3_.x = x_Global;
                  _loc3_.y = y_Global;
                  _loc3_.target = target;
                  _loc3_.xSpeed = rockPhase * sin_Global;
                  _loc3_.ySpeed = rockPhase * -cos_Global;
                  rockPhase = -rockPhase;
                  _loc3_.r = r;
                  _loc3_.damage = damage;
                  GameplayScene.bullets.addChild(_loc3_);
               }
               else
               {
                  _loc4_.x = x_Global;
                  _loc4_.y = y_Global;
                  if(_loc4_ is Enemy)
                  {
                     _loc2_ = _loc4_ as Enemy;
                     _loc2_.courseX = cos_Global * 3;
                     _loc2_.courseY = sin_Global * 3;
                     _loc2_.r = r_Global;
                     _loc2_.recalcGlobals();
                     GameplayScene.enemy.addChild(_loc2_);
                  }
                  else if(_loc4_ is Resource)
                  {
                     GameplayScene.resources.addChild(_loc4_);
                  }
               }
               target = getClosestAlive(GameplayScene.allFriends,quadRange);
            }
         }
         else if((GameplayScene.time & 0x1F) == 14)
         {
            target = getClosestAlive(GameplayScene.allFriends,quadRange);
         }
         super.update();
      }
      
      public function getClosestAlive(param1:Array, param2:int) : Unit
      {
         var _loc3_:Unit = null;
         var _loc4_:int = 0;
         for each(var _loc5_:Unit in param1)
         {
            if(_loc5_.currentHP > 0)
            {
               _loc4_ = x_Global - _loc5_.x_Global;
               _loc4_ *= _loc4_;
               _loc4_ = _loc4_ + ((y_Global - _loc5_.y_Global) * (y_Global - _loc5_.y_Global) - _loc5_.boundingR * 2);
               if(_loc4_ <= param2)
               {
                  param2 = _loc4_;
                  _loc3_ = _loc5_;
               }
            }
         }
         return _loc3_;
      }
   }
}

