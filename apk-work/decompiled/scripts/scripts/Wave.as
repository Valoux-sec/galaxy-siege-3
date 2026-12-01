package
{
   import engine.FlyText;
   import engine.system.MLocale;
   import gameObjects.Alien;
   import gameObjects.scenes.GameplayScene;
   
   public class Wave
   {
      
      private static var currentWave:Wave;
      
      private static var globalWave:Wave;
      
      private static var waveNum:int;
      
      private static var all:Array = [];
      
      public var pos:Number;
      
      private var bigCount:int = 0;
      
      private var midCount:int = 0;
      
      private var smallCount:int = 0;
      
      private var bigSide:int;
      
      private var midSide:int;
      
      private var smallSide:int;
      
      private var seed:int;
      
      public function Wave(param1:int, param2:Number)
      {
         super();
         this.pos = param2;
         bigCount = 0;
         midCount = 0;
         smallCount = 0;
         if(Galaxy.bigPresent)
         {
            bigCount = Math.round(Random.rnd() * (param1 / 16));
            param1 -= bigCount * 16;
         }
         if(Galaxy.midPresent)
         {
            midCount = Math.round(Random.rnd() * (param1 / 4));
            param1 -= midCount * 4;
         }
         if(Galaxy.smallPresent)
         {
            smallCount = Math.round(Random.rnd() * param1);
            param1 -= smallCount;
         }
         if(Galaxy.smallPresent)
         {
            smallCount += Math.ceil(param1);
         }
         else if(Galaxy.midPresent)
         {
            midCount += Math.ceil(param1 / 4);
         }
         else if(Galaxy.bigPresent)
         {
            bigCount += Math.ceil(param1 / 16);
         }
         bigSide = Random.g();
         smallSide = Random.g();
         midSide = Random.g();
      }
      
      public static function init(param1:int) : void
      {
         var _loc5_:int = 0;
         var _loc2_:Number = NaN;
         var _loc4_:Wave = null;
         Random.seed(param1 + 44);
         waveNum = 1;
         all.length = 0;
         var _loc3_:int = 2 + Random.rnd() * 2;
         var _loc6_:int = Galaxy.galaxyPower;
         var _loc7_:Number = 1 / (_loc3_ + 1);
         while(_loc3_ > 0)
         {
            _loc5_ = _loc6_ * 0.28;
            _loc6_ -= _loc5_;
            _loc2_ = _loc3_ * _loc7_;
            _loc2_ = Galaxy.galaxySize * (_loc2_ + 0.1 * Random.rnd());
            _loc4_ = new Wave(_loc5_,_loc2_);
            all.push(_loc4_);
            _loc3_--;
         }
         globalWave = new Wave(_loc6_,0);
         globalWave.pos = Galaxy.galaxySize / 10;
         currentWave = null;
         all.sortOn("pos",16);
      }
      
      public static function spawnProcess(param1:Number) : void
      {
         var _loc2_:Wave = null;
         if(!currentWave && all.length > 0)
         {
            _loc2_ = all[0];
            if(param1 >= _loc2_.pos)
            {
               FlyText.flyText(MLocale.g("WAVE") + " " + waveNum);
               waveNum = waveNum + 1;
               currentWave = _loc2_;
               all.shift();
            }
         }
         if(currentWave)
         {
            GameplayScene.lockScreenCounter = 35;
            currentWave.spawn();
            if(currentWave.isEmpty())
            {
               currentWave = null;
            }
         }
         if(globalWave.pos <= param1)
         {
            globalWave.spawnGlobal();
         }
      }
      
      private function spawnGlobal() : void
      {
         Random.seed(seed);
         var _loc1_:Number = (Galaxy.galaxySize - pos) / (bigCount + midCount + smallCount) * (Random.rnd() * 3);
         if(_loc1_ <= 0)
         {
            trace("zero");
         }
         pos += _loc1_;
         spawnOne();
         if(isEmpty())
         {
            pos = 1.7976931348623157e+308;
         }
         seed = Random.r;
      }
      
      private function spawnOne() : void
      {
         var _loc1_:int = 0;
         if(isEmpty())
         {
            return;
         }
         while(true)
         {
            _loc1_ = Random.g() & 0xFF;
            if(_loc1_ < 150 && smallCount > 0)
            {
               break;
            }
            if(_loc1_ < 230)
            {
               if(midCount > 0)
               {
                  midCount = midCount - 1;
                  GameplayScene.spawnAlienAtSide("alien_M",Alien.settingsMiddle,midSide,-15);
                  return;
               }
            }
            if(bigCount > 0)
            {
               bigCount = bigCount - 1;
               GameplayScene.spawnAlienAtSide("alien_B",Alien.settingsBig,bigSide,-35);
               return;
            }
         }
         GameplayScene.spawnAlienAtSide("alien_L",Alien.settingsSmall,smallSide,0);
         smallCount = smallCount - 1;
      }
      
      private function spawn() : void
      {
         Random.seed(seed);
         while(Unit.enemies.length < 130 && !isEmpty())
         {
            spawnOne();
         }
         seed = Random.r;
      }
      
      public function isEmpty() : Boolean
      {
         return midCount <= 0 && smallCount <= 0 && bigCount <= 0;
      }
   }
}

