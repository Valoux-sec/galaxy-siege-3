package gameObjects.boss
{
   import engine.MDisplayObjectContainer;
   import engine.MMovieClip;
   import engine.MSprite;
   import gameObjects.Unit;
   
   public class BossDetail extends MSprite
   {
      
      public var owner:Unit;
      
      public function BossDetail()
      {
         super();
      }
      
      override public function constructor() : void
      {
         var _loc1_:MDisplayObjectContainer = null;
         try
         {
            _loc1_ = parent;
            while(!(_loc1_ is Unit))
            {
               _loc1_ = _loc1_.parent;
            }
            owner = _loc1_ as Unit;
         }
         catch(e:Error)
         {
         }
      }
      
      override public function update() : void
      {
         var _loc1_:MDisplayObjectContainer = null;
         if(owner.currentHP <= 0)
         {
            _loc1_ = parent;
            while(_loc1_)
            {
               if(_loc1_ is MMovieClip)
               {
                  (_loc1_ as MMovieClip).stop();
               }
               _loc1_ = _loc1_.parent;
            }
            remove();
         }
         tint = owner.tint;
      }
   }
}

