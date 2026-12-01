package gameObjects
{
   import engine.MDisplayObjectContainer;
   import engine.MMovieClip;
   import engine.MSprite;
   
   public class AlienBaseItem extends MDisplayObjectContainer
   {
      
      private static var f2delay:int;
      
      private static var all:Array = [];
      
      public function AlienBaseItem()
      {
         super();
      }
      
      public static function clearList() : void
      {
         all.length = 0;
      }
      
      public static function stopAll() : void
      {
         for each(var _loc1_:AlienBaseItem in all)
         {
            for each(var _loc2_:MSprite in _loc1_.childrens)
            {
               if(_loc2_ is MMovieClip)
               {
                  (_loc2_ as MMovieClip).stopRecursive();
               }
            }
         }
      }
      
      public static function playAll() : void
      {
         for each(var _loc1_:AlienBaseItem in all)
         {
            for each(var _loc2_:MSprite in _loc1_.childrens)
            {
               if(_loc2_ is MMovieClip)
               {
                  (_loc2_ as MMovieClip).playRecursive();
               }
            }
         }
      }
      
      public static function globalUpdate() : void
      {
         f2delay = f2delay - 1;
         if(f2delay == 0)
         {
            frame1forAll();
         }
      }
      
      public static function destroyAll() : void
      {
         for each(var _loc1_:AlienBaseItem in all)
         {
            for each(var _loc2_:MSprite in _loc1_.childrens)
            {
               destroyAllr(_loc2_);
            }
            _loc1_.remove();
         }
         clearList();
      }
      
      public static function destroyAllr(param1:MSprite) : void
      {
         LosedDetail.makeLosedIt(param1 as MSprite);
         var _loc2_:Array = (param1 as MSprite).childrens;
         for each(var _loc3_:MSprite in _loc2_)
         {
            destroyAllr(_loc3_);
         }
      }
      
      public static function frame2forAll() : void
      {
         for each(var _loc1_:AlienBaseItem in all)
         {
            for each(var _loc2_:MSprite in _loc1_.childrens)
            {
               frame2r(_loc2_);
            }
         }
         f2delay = 30;
      }
      
      private static function frame2r(param1:MSprite) : void
      {
         if(param1.animation != 183)
         {
            param1.frame = 2;
         }
         for each(var _loc2_:MSprite in param1.childrens)
         {
            frame2r(_loc2_);
         }
      }
      
      public static function frame1forAll() : void
      {
         for each(var _loc1_:AlienBaseItem in all)
         {
            for each(var _loc2_:MSprite in _loc1_.childrens)
            {
               frame1r(_loc2_);
            }
         }
      }
      
      private static function frame1r(param1:MSprite) : void
      {
         if(param1.animation != 183)
         {
            param1.frame = 1;
         }
         for each(var _loc2_:MSprite in param1.childrens)
         {
            frame1r(_loc2_);
         }
      }
      
      override public function constructor() : void
      {
         all.push(this);
      }
   }
}

