package engine.achievements
{
   import engine.MButton;
   import engine.MDisplayObject;
   import engine.MMovieClip;
   import engine.MSprite;
   import flash.geom.Rectangle;
   
   public class MSelectionHighlighter extends MMovieClip
   {
      
      public var selectedObject:MDisplayObject;
      
      public var lt:MSprite;
      
      public var rt:MSprite;
      
      public var lb:MSprite;
      
      public var rb:MSprite;
      
      public function MSelectionHighlighter()
      {
         super();
      }
      
      override public function constructor() : void
      {
         select();
      }
      
      public function select(param1:MDisplayObject = null) : void
      {
         selectedObject = param1;
         if(param1)
         {
            resetTimeLine();
            play();
         }
         else
         {
            stop();
         }
      }
      
      override public function update() : void
      {
         var _loc1_:Rectangle = null;
         var _loc3_:Number = NaN;
         var _loc2_:Number = NaN;
         if(selectedObject)
         {
            if(alpha < 1)
            {
               alpha += 0.1;
            }
            if(selectedObject is MButton)
            {
               _loc1_ = (selectedObject as MButton).rect;
               if(lt)
               {
                  lt.x = _loc1_.left;
                  lt.y = _loc1_.top;
               }
               if(rt)
               {
                  rt.x = _loc1_.right;
                  rt.y = _loc1_.top;
               }
               if(rb)
               {
                  rb.x = _loc1_.right;
                  rb.y = _loc1_.bottom;
               }
               if(lb)
               {
                  lb.x = _loc1_.left;
                  lb.y = _loc1_.bottom;
               }
            }
            else
            {
               if(isNaN(selectedObject.w_Global))
               {
                  this.alpha = 0;
                  return;
               }
               _loc3_ = Math.abs(selectedObject.w_Global);
               _loc2_ = Math.abs(selectedObject.h_Global);
               if(lt)
               {
                  lt.x = -_loc3_;
                  lt.y = -_loc2_;
               }
               if(rt)
               {
                  rt.x = _loc3_;
                  rt.y = -_loc2_;
               }
               if(rb)
               {
                  rb.x = _loc3_;
                  rb.y = _loc2_;
               }
               if(lb)
               {
                  lb.x = -_loc3_;
                  lb.y = _loc2_;
               }
            }
            x = selectedObject.x_Global;
            y = selectedObject.y_Global;
            r = selectedObject.r_Global;
         }
         else if(alpha > 0)
         {
            alpha -= 0.1;
         }
      }
   }
}

