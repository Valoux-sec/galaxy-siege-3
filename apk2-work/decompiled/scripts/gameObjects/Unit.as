package gameObjects
{
   import engine.MSprite;
   import gameObjects.scenes.GameplayScene;
   
   public class Unit extends MSprite
   {
      
      public static var teleportationTime:Boolean;
      
      public static var phase:int = 0;
      
      public var damage:int;
      
      public var firerate:int;
      
      public var HP:int;
      
      public var range:int;
      
      public var quadRange:int;
      
      public var bounding:Number;
      
      public var die_anim:int;
      
      public var boundingR:Number;
      
      public var currentHP:Number;
      
      public var target:Unit;
      
      public function Unit()
      {
         super();
      }
      
      override public function constructor() : void
      {
         currentHP = HP;
         target = null;
         boundingR = bounding * bounding;
         quadRange = range * range;
      }
      
      override public function update() : void
      {
         if(tint > 0)
         {
            tint -= 0.15;
         }
         else
         {
            tint = 0;
         }
      }
      
      public function dist(param1:Unit) : int
      {
         return (param1.x_Global - x_Global) * (param1.x_Global - x_Global) + (param1.y_Global - y_Global) * (param1.y_Global - y_Global);
      }
      
      public function onDie() : void
      {
         animation = die_anim;
         animSpeed = 0.2;
         xSpeed *= 0.2;
         ySpeed *= 0.2;
         GameplayScene.instance.addChild(this);
      }
      
      public function onDamage(param1:int) : void
      {
         if(teleportationTime)
         {
            return;
         }
         if(currentHP > 0)
         {
            currentHP -= param1;
            if(param1 > 0)
            {
               tint = 0.6;
               if(currentHP <= 0)
               {
                  onDie();
                  currentHP = 0;
               }
            }
         }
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
      
      public function getBiggestAlive(param1:Array, param2:int) : Unit
      {
         var _loc3_:Unit = null;
         var _loc4_:int = 0;
         var _loc6_:int = 0;
         for each(var _loc5_:Unit in param1)
         {
            if(_loc5_.currentHP > _loc6_)
            {
               _loc4_ = x_Global - _loc5_.x_Global;
               _loc4_ *= _loc4_;
               _loc4_ = _loc4_ + ((y_Global - _loc5_.y_Global) * (y_Global - _loc5_.y_Global) - _loc5_.boundingR * 2);
               if(_loc4_ <= param2)
               {
                  _loc6_ = _loc5_.currentHP;
                  _loc3_ = _loc5_;
               }
            }
         }
         return _loc3_;
      }
      
      public function getLittlesAlive(param1:Array, param2:int) : Unit
      {
         var _loc3_:Unit = null;
         var _loc4_:int = 0;
         var _loc6_:int = 2147483647;
         for each(var _loc5_:Unit in param1)
         {
            if(_loc5_.currentHP < _loc6_)
            {
               _loc4_ = x_Global - _loc5_.x_Global;
               _loc4_ *= _loc4_;
               _loc4_ = _loc4_ + ((y_Global - _loc5_.y_Global) * (y_Global - _loc5_.y_Global) - _loc5_.boundingR * 2);
               if(_loc4_ <= param2)
               {
                  _loc6_ = _loc5_.currentHP;
                  _loc3_ = _loc5_;
               }
            }
         }
         return _loc3_;
      }
   }
}

