package gameObjects
{
   import engine.MDisplayObjectContainer;
   import engine.MSprite;
   import engine.system.stepTo;
   
   public class Effect extends MSprite
   {
      
      public var type:int;
      
      private var animShowed:Boolean;
      
      public var HPrepair:int;
      
      public function Effect()
      {
         super();
      }
      
      public static function applyFirst(param1:MDisplayObjectContainer, param2:int) : void
      {
         if(param2 == 1)
         {
            param1.alpha = 0;
         }
      }
      
      override public function constructor() : void
      {
         animShowed = false;
         r = int(Math.random() * 4) * 3.141592653589793 / 2;
         HPrepair = 0;
      }
      
      override public function update() : void
      {
         var _loc2_:Module = null;
         var _loc1_:int = 0;
         if(type == 0)
         {
            parent.alpha -= 0.04;
            if(parent.alpha < -0.05)
            {
               if(parent is Module)
               {
                  (parent as Module).currentHP = 0;
               }
               remove();
               return;
            }
         }
         else if(type == 1)
         {
            parent.alpha = stepTo(parent.alpha,1,0.04);
            if(animation == 0)
            {
               if(parent.alpha >= 1)
               {
                  remove();
                  return;
               }
            }
         }
         if(parent.alpha > 0)
         {
            alpha = 1 / parent.alpha;
         }
         if(frame >= 1)
         {
            animShowed = true;
         }
         else if(animShowed)
         {
            remove();
         }
         else if(type == 2)
         {
            _loc2_ = parent as Module;
            if(_loc2_ && _loc2_.currentHP > 0)
            {
               HPrepair = _loc2_.HP / 2;
            }
         }
         _loc2_ = parent as Module;
         if(_loc2_ && HPrepair > 0 && _loc2_.currentHP > 0)
         {
            _loc2_ = parent as Module;
            if(_loc2_)
            {
               _loc1_ = totalFrames - frame;
               _loc1_ = HPrepair / _loc1_;
               _loc2_.currentHP += _loc1_;
               HPrepair -= _loc1_;
               if(_loc2_.currentHP > _loc2_.HP)
               {
                  _loc2_.currentHP = _loc2_.HP;
               }
               _loc2_.onDamage(0);
            }
         }
      }
   }
}

