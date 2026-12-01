package
{
   import flash.geom.Point;
   import gameObjects.scenes.Hangar;
   
   public class AwardRecord
   {
      
      private static var unlocked:Array;
      
      private static var all:Array = new Array(new AwardRecord(5,10,0,0.5),new AwardRecord(25,3,7,0.11),new AwardRecord(15,20,-2),new AwardRecord(10,20,-2),new AwardRecord(30,20,-2),new AwardRecord(20,10,-2),new AwardRecord(40,10,40,0.3),new AwardRecord(55,2,9,0.1),new AwardRecord(57,3,7,0.1),new AwardRecord(56,1,11,0.1));
      
      private var type:int;
      
      private var maxLevel:int;
      
      private var minLimit:int;
      
      public var currentFortuneNum:Number;
      
      public var currentUnlockedLVL:int;
      
      private var fortune:Number;
      
      public function AwardRecord(param1:int, param2:int, param3:int, param4:Number = 1)
      {
         super();
         this.type = param1;
         this.maxLevel = param2;
         this.minLimit = param3;
         this.fortune = param4;
      }
      
      public static function getRandomTypeAndLevel(param1:int, param2:int = -1) : Point
      {
         var _loc4_:Number = NaN;
         var _loc6_:int = 0;
         unlocked = Hangar.getUnlockedModules();
         var _loc3_:Array = [];
         for each(var _loc5_:AwardRecord in all)
         {
            if(param1 >= _loc5_.minLimit)
            {
               if(_loc5_.getCurentLevel() < _loc5_.maxLevel)
               {
                  _loc3_.push(_loc5_);
               }
            }
         }
         _loc3_.sortOn("currentFortuneNum",16);
         while(_loc3_.length > 0)
         {
            _loc4_ = Random.g() % _loc3_.length / _loc3_.length;
            _loc4_ *= _loc4_;
            _loc6_ = Math.round(_loc4_ * _loc3_.length);
            _loc5_ = _loc3_.splice(_loc6_,1)[0];
            if(_loc5_.type != param2 || _loc3_.length < 0)
            {
               return new Point(_loc5_.type,_loc5_.currentUnlockedLVL + 1);
            }
         }
         return null;
      }
      
      private function getCurentLevel() : int
      {
         currentUnlockedLVL = 0;
         for each(var _loc1_:Point in unlocked)
         {
            if(_loc1_.x == type)
            {
               if(_loc1_.y > currentUnlockedLVL)
               {
                  currentUnlockedLVL = _loc1_.y;
               }
            }
         }
         currentFortuneNum = Math.max(1,currentUnlockedLVL) / Math.min(10,maxLevel) + Random.rnd() * 0.0001;
         currentFortuneNum /= fortune;
         return currentUnlockedLVL;
      }
   }
}

