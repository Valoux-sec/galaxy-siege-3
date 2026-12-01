package generators
{
   import flash.display.BitmapData;
   import gameObjects.Resource;
   import gameObjects.scenes.GameplayScene;
   
   public class MapGenerator
   {
      
      private static var W:int;
      
      private static var H:int;
      
      private static var mid:int;
      
      public function MapGenerator()
      {
         super();
      }
      
      public function generateSize(param1:int) : void
      {
         var _loc2_:int = 0;
         if(param1 == 0)
         {
            _loc2_ = 42;
         }
         else
         {
            _loc2_ = Math.min(30,param1);
            _loc2_ += Random.g() % _loc2_;
            _loc2_ += 25;
            _loc2_ *= 2;
         }
         _loc2_ = Math.min(128,_loc2_);
         Galaxy.W = 18 + Math.min(8,param1 / 10);
         Galaxy.H = _loc2_;
         W = Galaxy.W;
         H = Galaxy.H;
         GameplayScene.boundLeft = 12;
         GameplayScene.boundRight = W * 50 - 12;
         GameplayScene.boundUp = 12;
         GameplayScene.boundDown = H * 50 - 12;
         GameplayScene.shipStartX = W * 25;
         GameplayScene.shipStartY = H * 50 - GameplayScene.ship.height;
         GameplayScene.alienLairX = W * 25;
         GameplayScene.alienLairY = 825;
         Galaxy.galaxySize = (H - 12) * 50;
      }
      
      public function generateMap(param1:Vector.<Vector.<Boolean>>, param2:int) : void
      {
         var _loc6_:int = 0;
         var _loc8_:int = 0;
         var _loc4_:int = 0;
         var _loc5_:int = 0;
         Random.seed(param2);
         var _loc7_:int = W / 2;
         var _loc3_:BitmapData = new BitmapData(W,H,false,0);
         _loc3_.perlinNoise(5 + Random.g() % 8,5 + Random.g() % 8,10,Random.g(),false,true,1,true);
         var _loc9_:int = 13;
         _loc6_ = 0;
         while(_loc6_ < W)
         {
            _loc8_ = 0;
            while(_loc8_ < H)
            {
               _loc4_ = _loc3_.getPixel(_loc6_,_loc8_) & 0xFF;
               _loc4_ = _loc4_ / 16;
               _loc4_ = _loc4_ + Math.max(Math.abs(_loc6_ - _loc7_),-_loc8_ + 11);
               param1[_loc6_][_loc8_] = _loc4_ > _loc9_;
               _loc8_++;
            }
            _loc6_++;
         }
         _loc8_ = H - 1;
         while(_loc8_ > 4)
         {
            _loc5_ = _loc7_ + 4 + (Random.g() & 1);
            _loc6_ = _loc7_ - 4 - (Random.g() & 1);
            while(_loc6_ <= _loc5_)
            {
               param1[_loc6_][_loc8_] = false;
               _loc6_++;
            }
            _loc8_--;
         }
         _loc3_.dispose();
      }
      
      public function getCurrentPos(param1:Number, param2:Number) : Number
      {
         return Math.abs(H * 50 - param2);
      }
      
      public function placeResource(param1:Resource) : void
      {
         var _loc3_:int = (Random.rnd() * (H - 20) + 12) * 50;
         var _loc2_:int = W * 25;
         var _loc4_:Number = 50 + 50 * (Random.g() % 2);
         if((Random.g() & 1) == 0)
         {
            _loc4_ = -_loc4_;
         }
         while(!(_loc2_ < 1 || _loc2_ > H - 2 || GameplayScene.isGround(_loc2_,_loc3_)))
         {
            _loc2_ += _loc4_;
         }
         _loc2_ -= _loc4_;
         param1.x = _loc2_ + Math.random() * 50 - 25;
         param1.y = _loc3_ + Math.random() * 50 - 25;
         param1.moving = false;
      }
   }
}

