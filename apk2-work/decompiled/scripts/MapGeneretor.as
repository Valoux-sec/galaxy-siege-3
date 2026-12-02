package
{
   import engine.Lib;
   import gameObjects.Enemy;
   import gameObjects.MapSelector;
   import gameObjects.scenes.GameplayScene;
   import gameObjects.scenes.Hangar;
   import gameObjects.scenes.MapScene;
   
   public class MapGeneretor
   {
      
      private static var enemyList:Array;
      
      private static var enemyDangerous:Array;
      
      private static var s:SpawnInfo;
      
      private static var spawns:Array;
      
      private static var dangerCount:int;
      
      private static var p:MapSelector;
      
      public function MapGeneretor()
      {
         super();
      }
      
      public static function makeSpawnMap() : void
      {
         var _loc7_:Enemy = null;
         var _loc2_:Number = NaN;
         var _loc8_:Number = NaN;
         var _loc10_:int = 0;
         var _loc3_:Number = NaN;
         var _loc5_:Number = NaN;
         var _loc4_:Number = NaN;
         var _loc6_:Number = NaN;
         p = MapScene.getCurrentPlanet();
         enemyList = [];
         enemyDangerous = [];
         enemyList = MapScene.getCurrentPlanet().g_enemies.split(",");
         enemyList.sort();
         enemyDangerous.length = 0;
         for(var _loc12_:String in enemyList)
         {
            enemyList[_loc12_] = "enmr_" + enemyList[_loc12_];
            _loc7_ = Lib.loadObject(enemyList[_loc12_]) as Enemy;
            enemyDangerous[enemyList[_loc12_]] = _loc7_.danger;
         }
         spawns = GameplayScene.spawns;
         spawns.length = 0;
         Random.seed(Hangar.SEED + MapScene.getCurrentPlanet().x * 100);
         dangerCount = p.g_enemyHPCount * 0.15;
         var _loc11_:Number = p.g_len * (0.3 + Random.g() % 100 / 1000);
         while(dangerCount > 0)
         {
            addEnemySpawn(_loc11_ + p.g_len * (Random.g() % 100 / 2000));
         }
         dangerCount = p.g_enemyHPCount * 0.25;
         _loc11_ = p.g_len * (0.6 + Random.g() % 100 / 1000);
         while(dangerCount > 0)
         {
            addEnemySpawn(_loc11_ + p.g_len * (Random.g() % 100 / 2000));
         }
         var _loc9_:int = p.g_len - 30;
         var _loc1_:int = 30;
         if(GameplayScene.currentLevel == 0)
         {
            _loc9_ -= 120;
            _loc1_ += 120;
         }
         dangerCount = p.g_enemyHPCount * 0.6;
         while(dangerCount > 0)
         {
            addEnemySpawn(Random.g() % _loc9_ + _loc1_);
         }
         if(p.g_boss)
         {
            _loc2_ = 25 + Random.g() % 700;
            _loc8_ = 100 + Random.g() % (p.g_len - 450);
            if(!GameplayScene.containerTaked)
            {
               addContainerSpawn(_loc8_,_loc2_);
            }
            _loc10_ = 0;
            while(_loc10_ < p.g_len)
            {
               addFuelSpawn(200 + Random.g() % (p.g_len - 400),100 + Random.g() % (p.g_len - 450));
               _loc10_ += 700;
            }
            _loc3_ = p.g_len * 0.4;
            _loc5_ = p.g_len * 0.7;
            _loc4_ = 30 + Random.g() % 390;
            _loc6_ = 30 + Random.g() % 390;
            if(GameplayScene.currentLevel == 0)
            {
               _loc3_ = p.g_len * 0;
               _loc5_ = p.g_len * 0.3;
            }
            _loc3_ += p.g_len * (Random.g() % 100 / 1000);
            _loc5_ += p.g_len * (Random.g() % 100 / 1000);
            if(GameplayScene.levelIronMinDist < _loc3_)
            {
               dangerCount = GameplayScene.levelIrons * 0.2;
               while(dangerCount > 0)
               {
                  addIronSpawn(_loc3_ + Random.g() % 80,_loc4_ + Random.g() % 300);
               }
            }
            if(GameplayScene.levelIronMinDist < _loc5_)
            {
               dangerCount = GameplayScene.levelIrons * 0.3;
               while(dangerCount > 0)
               {
                  addIronSpawn(_loc5_ + Random.g() % 80,_loc6_ + Random.g() % 300);
               }
            }
            dangerCount = GameplayScene.levelIrons * 0.5;
            while(dangerCount > 1)
            {
               addIronSpawn(GameplayScene.levelIronMinDist + Random.g() % (int(p.g_len - GameplayScene.levelIronMinDist)),25 + Random.g() % 700);
            }
            addIronSpawn(GameplayScene.levelIronMinDist,25 + Random.g() % 700);
            if(GameplayScene.levelStarsMinDist < _loc3_)
            {
               dangerCount = GameplayScene.levelStars * 0.2;
               while(dangerCount > 0)
               {
                  addStarSpawn(_loc3_ + Random.g() % 80,_loc4_ + Random.g() % 300);
               }
            }
            if(GameplayScene.levelStarsMinDist < _loc5_)
            {
               dangerCount = GameplayScene.levelStars * 0.3;
               while(dangerCount > 0)
               {
                  addStarSpawn(_loc5_ + Random.g() % 80,_loc6_ + Random.g() % 300);
               }
            }
            dangerCount = GameplayScene.levelStars * 0.5;
            while(dangerCount > 1)
            {
               addStarSpawn(GameplayScene.levelStarsMinDist + Random.g() % (int(p.g_len - GameplayScene.levelStarsMinDist)),25 + Random.g() % 700);
            }
            addStarSpawn(GameplayScene.levelStarsMinDist,25 + Random.g() % 700);
         }
         spawns.sortOn("dist",16);
      }
      
      private static function addContainerSpawn(param1:Number, param2:Number) : void
      {
         s = new SpawnInfo("res_cont",param1,param2,1);
         spawns.push(s);
      }
      
      private static function addIronSpawn(param1:Number, param2:Number) : void
      {
         s = new SpawnInfo("res_iron",param1,param2,1);
         spawns.push(s);
         dangerCount = dangerCount - 1;
      }
      
      private static function addStarSpawn(param1:Number, param2:Number) : void
      {
         s = new SpawnInfo("res_star",param1,param2,1);
         spawns.push(s);
         dangerCount = dangerCount - 1;
      }
      
      private static function addFuelSpawn(param1:Number, param2:Number) : void
      {
         s = new SpawnInfo("res_fuel",param1,param2,1);
         spawns.push(s);
         dangerCount = dangerCount - 1;
      }
      
      private static function addEnemySpawn(param1:Number) : void
      {
         var _loc3_:Number = Random.g() % 1000 / 1000;
         _loc3_ *= _loc3_ * _loc3_;
         var _loc2_:String = enemyList[int(_loc3_ * enemyList.length)];
         var _loc4_:int = 10;
         while(enemyDangerous[_loc2_] > dangerCount && _loc4_ > 0)
         {
            _loc2_ = enemyList[Random.g() % enemyList.length];
            _loc4_--;
         }
         s = new SpawnInfo(_loc2_,param1,Random.g() % 550 + 100);
         spawns.push(s);
         dangerCount -= enemyDangerous[_loc2_];
      }
   }
}

