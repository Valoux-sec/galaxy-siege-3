package
{
   import gameObjects.Module;
   
   public class ParametersSet
   {
      
      private var HP:ParameterRange;
      
      private var damage:ParameterRange;
      
      private var range:ParameterRange;
      
      private var fuel:ParameterRange;
      
      private var capacity:ParameterRange;
      
      private var delay:ParameterRange;
      
      private var price:ParameterRange;
      
      private var bulletsCount:ParameterRange;
      
      private var all:Array = [];
      
      private var cache:Array = [];
      
      public function ParametersSet()
      {
         super();
      }
      
      public function setHP(param1:Number, param2:Number = 1, param3:Number = 1) : void
      {
         HP = new ParameterRange(param1,param2,param3);
         all.push(HP);
      }
      
      public function setDamage(param1:Number, param2:Number = 1, param3:Number = 1) : void
      {
         damage = new ParameterRange(param1,param2,param3);
         all.push(damage);
      }
      
      public function setRange(param1:Number, param2:Number = 1, param3:Number = 30) : void
      {
         range = new ParameterRange(param1,param2,0);
         range.stepAbs = param3;
         all.push(range);
      }
      
      public function setFuel(param1:Number, param2:Number = 1, param3:Number = 1) : void
      {
         fuel = new ParameterRange(param1,param2,param3);
         all.push(fuel);
      }
      
      public function setCapacity(param1:Number, param2:Number = 1, param3:Number = 1) : void
      {
         capacity = new ParameterRange(param1,param2,param3);
         all.push(capacity);
      }
      
      public function setDelay(param1:Number, param2:Number = 1, param3:Number = 1) : void
      {
         delay = new ParameterRange(param1,param2,param3);
         delay.stepMin = 1 / delay.stepMin;
         delay.stepRange = 1 / (1 + delay.stepRange) - 1;
         all.push(delay);
         delay.minVal = 8;
      }
      
      public function setBulletsCount(param1:Number, param2:Number = 1, param3:Number = 1) : void
      {
         bulletsCount = new ParameterRange(param1,param2,0);
         bulletsCount.stepAbs = param3;
         all.push(bulletsCount);
      }
      
      public function setPrice(param1:Number, param2:Number = 1, param3:Number = 1) : void
      {
         price = new ParameterRange(param1,2,param3);
         price.stepMin = 1.3 * param3;
         price.minAbsStep = 3 * param3;
         price.stepRange = 0.3 * param3;
      }
      
      public function getValues(param1:Module) : void
      {
         var _loc6_:Object = null;
         var _loc3_:int = 0;
         var _loc4_:int = 0;
         var _loc5_:int = 0;
         if(!cache[param1.level])
         {
            _loc6_ = {};
            Random.seed(param1.type * 12567);
            price.reset();
            for each(var _loc2_:ParameterRange in all)
            {
               _loc2_.reset();
            }
            _loc3_ = 1;
            while(_loc3_ < param1.level)
            {
               _loc4_ = 0;
               _loc5_ = 0;
               while(_loc5_ < 2)
               {
                  _loc2_ = all[_loc4_];
                  if(_loc2_.fortune >= Random.rnd())
                  {
                     _loc2_.step();
                     _loc5_++;
                  }
                  if(++_loc4_ >= all.length)
                  {
                     _loc4_ = 0;
                  }
               }
               price.priceStep(_loc3_);
               _loc3_++;
            }
            _loc6_.HP = g(HP);
            _loc6_.damage = g(damage);
            _loc6_.range = g(range);
            _loc6_.fuel = g(fuel);
            _loc6_.capacity = g(capacity);
            _loc6_.delay = g(delay);
            _loc6_.bulletsCount = g(bulletsCount);
            _loc6_.price = g(price);
            cache[param1.level] = _loc6_;
         }
         else
         {
            _loc6_ = cache[param1.level];
         }
         param1.HP = _loc6_.HP;
         param1.damage = _loc6_.damage;
         param1.range = _loc6_.range;
         param1.fuel = _loc6_.fuel;
         param1.capacity = _loc6_.capacity;
         param1.delay = _loc6_.delay;
         param1.bulletsCount = _loc6_.bulletsCount;
         param1.price = _loc6_.price;
      }
      
      private function g(param1:ParameterRange) : int
      {
         if(param1)
         {
            return Math.floor(param1.currentValue);
         }
         return 0;
      }
   }
}

