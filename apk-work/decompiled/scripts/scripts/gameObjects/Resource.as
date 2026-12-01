package gameObjects
{
   import engine.MSprite;
   import engine.achievements.AchievementButton;
   import gameObjects.scenes.Hangar;
   
   public class Resource extends MSprite
   {
      
      public static var all:Array = [];
      
      public var moving:Boolean = false;
      
      public function Resource()
      {
         super();
      }
      
      public static function clear() : void
      {
         all.length = 0;
      }
      
      public static function applyCollectedResourcesToBase(param1:Array) : void
      {
         if(param1)
         {
            for each(var _loc2_:String in param1)
            {
               switch(_loc2_)
               {
                  case "res_cont":
                     Hangar.addContainer();
                     break;
                  case "res_R":
                     Hangar.addCrystalR();
                     break;
                  case "res_G":
                     Hangar.addCrystalG();
                     break;
                  case "res_B":
                     Hangar.addCrystalB();
                     break;
                  case "res_aust":
                     AchievementButton.giveIt("SAVE20");
                     Hangar.addContainer(-20);
                     break;
                  case "res_enginer":
                     AchievementButton.giveIt("SAVE20");
                     Hangar.addContainer(-30);
               }
            }
            param1.length = 0;
         }
      }
      
      public static function getClosest(param1:int, param2:int, param3:int) : Resource
      {
         var _loc4_:Resource = null;
         var _loc5_:int = 0;
         var _loc6_:int = 0;
         param3 *= param3;
         for each(var _loc7_:Resource in all)
         {
            _loc5_ = _loc7_.x_Global - param1;
            _loc6_ = _loc7_.y_Global - param2;
            _loc5_ *= _loc5_;
            _loc6_ *= _loc6_;
            _loc5_ += _loc6_;
            if(_loc5_ <= param3)
            {
               _loc4_ = _loc7_;
               param3 = _loc5_;
            }
         }
         if(_loc4_)
         {
            _loc4_.dispose();
         }
         return _loc4_;
      }
      
      public function dispose() : void
      {
         var _loc1_:int = all.indexOf(this);
         all.splice(_loc1_,1);
      }
      
      public function addtolist() : void
      {
         all.push(this);
      }
      
      override public function update() : void
      {
         if(moving)
         {
            xSpeed *= 0.96;
            ySpeed *= 0.96;
            if(Math.abs(xSpeed) < 0.01)
            {
               if(Math.abs(ySpeed) < 0.01)
               {
                  if(Math.abs(rSpeed) < 0.0001)
                  {
                     moving = false;
                     xSpeed = 0;
                     ySpeed = 0;
                  }
               }
            }
         }
      }
      
      public function onTake() : Boolean
      {
         return true;
      }
      
      public function onTakeToHangar() : void
      {
      }
   }
}

