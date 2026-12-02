package gameObjects.boss
{
   import engine.MDisplayObjectContainer;
   
   public class Eye extends BossDetail
   {
      
      private var prevHP:int;
      
      private var delay:int;
      
      public function Eye()
      {
         super();
      }
      
      override public function constructor() : void
      {
         super.constructor();
         prevHP = owner.currentHP;
      }
      
      override public function update() : void
      {
         var _loc1_:MDisplayObjectContainer = null;
         if(!owner)
         {
            return;
         }
         if(prevHP > owner.currentHP || owner.currentHP <= 1)
         {
            if(owner.currentHP <= 0)
            {
               tint = 0;
               _loc1_ = parent;
               while(_loc1_)
               {
                  if(_loc1_ is BossDetail)
                  {
                     return;
                  }
                  _loc1_ = _loc1_.parent;
               }
               remove();
               return;
            }
            delay = 40;
            frame = 1;
            prevHP = owner.currentHP;
         }
         if(delay > 0)
         {
            delay = delay - 1;
            if(delay == 0)
            {
               frame = 0;
            }
         }
         tint = owner.tint;
      }
   }
}

