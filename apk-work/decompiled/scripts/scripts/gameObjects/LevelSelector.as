package gameObjects
{
   import engine.Lib;
   import engine.MButton;
   import engine.MSprite;
   import engine.MTextField;
   import gameObjects.scenes.GameplayScene;
   
   public class LevelSelector extends MButton
   {
      
      public var isMid:Boolean;
      
      public var title:MTextField;
      
      public var planet:MSprite;
      
      public var X:int;
      
      public var Y:int;
      
      public var available:Boolean = false;
      
      public var seed:int;
      
      public var level:int;
      
      public function LevelSelector()
      {
         super();
      }
      
      public function init(param1:int, param2:int) : void
      {
         var _loc4_:MSprite = null;
         this.X = param1;
         this.Y = param2;
         seed = GameplayScene.xyToSeed(param1,param2);
         Random.seed(seed);
         level = GameplayScene.xyToLevelNum(param1,param2);
         var _loc3_:Number = 1 - Random.rnd() * 0.5;
         title.x *= _loc3_;
         title.y *= _loc3_;
         planet.scale = _loc3_;
         Galaxy.generateName(seed);
         name = Galaxy.name;
         title.setText(name);
         if(isCompleted())
         {
            planet.frame = 0;
         }
         else
         {
            planet.frame = 7 - Math.min(6,(level / 126 + Random.rnd() * 0.3) * 5);
         }
         available = false;
         var _loc5_:Boolean = GameplayScene.levelIsCompleted(param1,param2);
         if(!_loc5_ && GameplayScene.maxCompletedLevelNum >= level - 1)
         {
            available = true;
            if(GameplayScene.maxCompletedLevelNum == level - 1)
            {
               planet.addChildAt(Lib.loadObject("map_hl"),0);
            }
         }
         if(!available && !_loc5_)
         {
            _loc4_ = Lib.loadObject("map_lock") as MSprite;
            planet.addChild(_loc4_);
         }
      }
      
      public function isCompleted() : Boolean
      {
         return GameplayScene.levelIsCompleted(X,Y);
      }
   }
}

